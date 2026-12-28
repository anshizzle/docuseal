# frozen_string_literal: true

module Mcp
  class PreviewTemplateController < McpBaseController
    SCHEMA = {
      name: 'preview_template',
      title: 'Preview Template',
      description: 'Preview a template by viewing its pages as images with a summary of placed fields. ' \
                   'Use this to verify field placement after creating a template.',
      inputSchema: {
        type: 'object',
        properties: {
          template_id: {
            type: 'integer',
            description: 'Template identifier'
          }
        },
        required: %w[template_id]
      },
      annotations: {
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: false
      }
    }.freeze

    def call
      @template = Template.accessible_by(current_ability).find(mcp_params['template_id'])
      authorize!(:read, @template)

      documents = @template.documents.preload(:blob)
      return render_tool_error('Template has no documents') if documents.empty?

      submitters_index = @template.submitters.index_by { |s| s['uuid'] }

      content = []
      content << { type: 'text', text: "Template: #{@template.name} (ID: #{@template.id})" }
      content << { type: 'text', text: "Edit URL: #{edit_template_url(@template)}" }

      documents.each do |document|
        preview_attachments = ActiveStorage::Attachment
                                .where(name: 'preview_images', record: document)
                                .preload(:blob)
                                .sort_by { |a| a.blob.filename.base.to_i }

        preview_attachments.each do |preview|
          image_data = preview.blob.download
          content_type = preview.blob.content_type || 'image/png'

          content << {
            type: 'image',
            data: Base64.strict_encode64(image_data),
            mimeType: content_type
          }
          content << { type: 'text', text: "Page #{preview.blob.filename.base.to_i + 1}" }
        end
      end

      fields_summary = @template.fields.filter_map do |field|
        next if field['name'].blank?

        area = field['areas']&.first
        {
          name: field['name'],
          type: field['type'],
          role: submitters_index[field['submitter_uuid']]&.dig('name'),
          page: area ? area['page'].to_i + 1 : nil,
          x: area&.dig('x'),
          y: area&.dig('y'),
          w: area&.dig('w'),
          h: area&.dig('h')
        }.compact
      end

      if fields_summary.any?
        content << { type: 'text', text: "Fields:\n#{fields_summary.to_json}" }
      else
        content << { type: 'text', text: 'No fields placed on this template.' }
      end

      render_tool_content(content)
    end
  end
end
