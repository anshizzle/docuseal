# frozen_string_literal: true

module Mcp
  class CreateTemplateWithFieldsController < McpBaseController
    FIELD_TYPES = %w[text signature initials date image stamp checkbox number phone select radio heading].freeze

    SCHEMA = {
      name: 'create_template_with_fields',
      title: 'Create Template with Fields',
      description: 'Create a document template from a PDF with fields placed at specific coordinates. ' \
                   'Use upload_document first to view the PDF pages and determine field positions. ' \
                   'Coordinates are normalized 0-1 (fraction of page width/height). Pages are 1-indexed.',
      inputSchema: {
        type: 'object',
        properties: {
          name: {
            type: 'string',
            description: 'Template name'
          },
          pdf_url: {
            type: 'string',
            description: 'URL of a PDF file to download'
          },
          pdf_base64: {
            type: 'string',
            description: 'Base64-encoded PDF data (use this OR pdf_url, not both)'
          },
          fields: {
            type: 'array',
            description: 'Fields to place on the document',
            items: {
              type: 'object',
              properties: {
                name: { type: 'string', description: 'Field name (e.g. "Signature", "Date", "Full Name")' },
                type: {
                  type: 'string',
                  enum: FIELD_TYPES,
                  description: 'Field type'
                },
                role: {
                  type: 'string',
                  description: 'Signing role name (e.g. "First Party", "Second Party"). ' \
                               'Fields with the same role are assigned to the same signer.'
                },
                page: { type: 'integer', description: 'Page number (1-indexed)' },
                x: { type: 'number', description: 'X position (0-1, fraction of page width, from left)' },
                y: { type: 'number', description: 'Y position (0-1, fraction of page height, from top)' },
                w: { type: 'number', description: 'Width (0-1, fraction of page width)' },
                h: { type: 'number', description: 'Height (0-1, fraction of page height)' }
              },
              required: %w[name type role page x y w h]
            }
          }
        },
        required: %w[name fields]
      },
      annotations: {
        readOnlyHint: false,
        destructiveHint: false,
        idempotentHint: false,
        openWorldHint: true
      }
    }.freeze

    def call
      account = current_user.account

      @template = Template.new(
        account:,
        author: current_user,
        folder: account.default_template_folder,
        source: :mcp,
        name: mcp_params['name'].to_s.presence || 'New Template',
        fields: [],
        schema: []
      )

      authorize!(:create, @template)

      Templates.maybe_assign_access(@template)

      pdf_data = fetch_pdf_data
      return render_tool_error('Provide either pdf_url or pdf_base64') if pdf_data.blank? && input_fields.any?

      @template.save!

      if pdf_data.present?
        file = build_upload_file(pdf_data)
        documents, = Templates::CreateAttachments.call(@template, { files: [file] })

        schema = documents.map do |doc|
          { attachment_uuid: doc.uuid, name: FilenameUtils.basename(doc.blob[:filename]) }
        end

        @template.update!(schema:)

        build_fields(documents.first) if input_fields.any? && documents.first
      end

      WebhookUrls.enqueue_events(@template, 'template.created')
      SearchEntries.enqueue_reindex(@template)

      render_tool_result(
        id: @template.id,
        name: @template.name,
        edit_url: edit_template_url(@template),
        field_count: @template.fields.size
      )
    end

    private

    def input_fields
      @input_fields ||= Array.wrap(mcp_params['fields'])
    end

    def fetch_pdf_data
      if mcp_params['pdf_url'].present?
        DownloadUtils.call(mcp_params['pdf_url']).body
      elsif mcp_params['pdf_base64'].present?
        Base64.decode64(mcp_params['pdf_base64'])
      end
    end

    def build_upload_file(pdf_data)
      tempfile = Tempfile.new(['mcp_upload', '.pdf'])
      tempfile.binmode
      tempfile.write(pdf_data)
      tempfile.rewind

      filename = mcp_params['name'].to_s.parameterize.presence || 'document'

      ActionDispatch::Http::UploadedFile.new(
        tempfile:,
        filename: "#{filename}.pdf",
        type: 'application/pdf'
      )
    end

    def build_fields(document)
      roles = input_fields.map { |f| f['role'] }.uniq
      submitters = roles.map { |role| { 'uuid' => SecureRandom.uuid, 'name' => role } }
      submitter_index = submitters.index_by { |s| s['name'] }

      fields = input_fields.map do |f|
        {
          'uuid' => SecureRandom.uuid,
          'name' => f['name'],
          'type' => f['type'],
          'required' => true,
          'submitter_uuid' => submitter_index.dig(f['role'], 'uuid'),
          'preferences' => {},
          'areas' => [{
            'uuid' => SecureRandom.uuid,
            'attachment_uuid' => document.uuid,
            'page' => (f['page'].to_i - 1).clamp(0, Float::INFINITY).to_i,
            'x' => f['x'].to_f,
            'y' => f['y'].to_f,
            'w' => f['w'].to_f,
            'h' => f['h'].to_f
          }]
        }
      end

      @template.update!(fields:, submitters:)
    end
  end
end
