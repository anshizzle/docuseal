# frozen_string_literal: true

module Api
  class TemplatesPdfController < ApiBaseController
    FIELD_TYPES = %w[text signature initials date image file stamp checkbox phone cells payment heading].freeze
    DEFAULT_FIELD_TYPE = 'text'

    def create
      template = Template.new
      template.account = current_account
      template.author = current_user
      template.source = 'api'
      template.name = params[:name].presence || 'Untitled'

      if params[:folder_name].present?
        template.folder = TemplateFolders.find_or_create_by_name(current_user, params[:folder_name])
      end

      template.external_id = params[:external_id] if params[:external_id].present?
      template.shared_link = params.fetch(:shared_link, true)

      authorize! :create, template

      documents_params = Array.wrap(params[:documents])

      raise Params::BaseValidator::InvalidParameterError, 'documents is required' if documents_params.blank?

      template.save!

      schema = []
      all_fields = []

      documents_params.each do |doc_params|
        file_data = resolve_file_data(doc_params)
        filename = doc_params[:name].presence || 'document.pdf'

        tempfile = Tempfile.new([filename, '.pdf'])
        tempfile.binmode
        tempfile.write(file_data)
        tempfile.rewind

        upload = ActionDispatch::Http::UploadedFile.new(
          tempfile: tempfile,
          filename: filename.end_with?('.pdf') ? filename : "#{filename}.pdf",
          type: 'application/pdf'
        )

        attachments = Templates::CreateAttachments.handle_pdf_or_image(
          template, upload, file_data,
          { password: doc_params[:password] }.compact_blank,
          extract_fields: params[:flatten] != true
        )

        Array.wrap(attachments).each do |attachment|
          schema << {
            'attachment_uuid' => attachment.uuid,
            'name' => FilenameUtils.basename(attachment.blob[:filename])
          }

          doc_fields = build_fields_from_params(doc_params[:fields], attachment, template)
          all_fields.concat(doc_fields)
        end
      ensure
        tempfile&.close
        tempfile&.unlink
      end

      template.schema = schema
      template.fields = all_fields if all_fields.present?
      template.save!

      WebhookUrls.enqueue_events(template, 'template.created')
      SearchEntries.enqueue_reindex(template)

      render json: Templates::SerializeForApi.call(template)
    end

    private

    def resolve_file_data(doc_params)
      if doc_params[:file].present?
        Base64.decode64(doc_params[:file])
      elsif doc_params[:url].present?
        resp = DownloadUtils.call(doc_params[:url])
        resp.body
      else
        raise Params::BaseValidator::InvalidParameterError, 'Each document requires a file (base64) or url'
      end
    end

    def build_fields_from_params(fields_params, attachment, template)
      return [] if fields_params.blank?

      submitter_cache = {}

      Array.wrap(fields_params).map do |field_params|
        role_name = field_params[:role].presence || 'Submitter'
        submitter_uuid = find_or_create_submitter(template, role_name, submitter_cache)

        field_type = field_params[:type].presence || DEFAULT_FIELD_TYPE
        field_type = DEFAULT_FIELD_TYPE unless field_type.in?(FIELD_TYPES)

        areas = Array.wrap(field_params[:areas].presence || [field_params.slice(:x, :y, :w, :h, :page)])
        areas = areas.select { |a| a[:x].present? || a['x'].present? }

        {
          'uuid' => SecureRandom.uuid,
          'submitter_uuid' => submitter_uuid,
          'name' => field_params[:name].presence || field_type.humanize,
          'type' => field_type,
          'required' => field_params.fetch(:required, true),
          'areas' => areas.map do |area|
            {
              'attachment_uuid' => attachment.uuid,
              'page' => (area[:page] || area['page'] || 1).to_i - 1,
              'x' => (area[:x] || area['x']).to_f,
              'y' => (area[:y] || area['y']).to_f,
              'w' => (area[:w] || area['w']).to_f,
              'h' => (area[:h] || area['h']).to_f
            }
          end
        }
      end
    end

    def find_or_create_submitter(template, role_name, cache)
      return cache[role_name] if cache[role_name]

      existing = template.submitters.find { |s| s['name'] == role_name }

      if existing
        cache[role_name] = existing['uuid']
      else
        uuid = SecureRandom.uuid
        template.submitters << { 'name' => role_name, 'uuid' => uuid }
        cache[role_name] = uuid
      end

      cache[role_name]
    end
  end
end
