# frozen_string_literal: true

module Mcp
  class UploadDocumentController < McpBaseController
    MAX_PAGES = 15
    JPEG_QUALITY = 60
    RENDER_WIDTH = 1000

    SCHEMA = {
      name: 'upload_document',
      title: 'Upload Document',
      description: 'Upload a PDF and view its pages as images. Provide either a URL or base64-encoded PDF data. ' \
                   'Returns each page as an image so you can see the document content and plan field placement.',
      inputSchema: {
        type: 'object',
        properties: {
          filename: {
            type: 'string',
            description: 'Filename for the document (e.g. "contract.pdf")'
          },
          pdf_url: {
            type: 'string',
            description: 'URL of a PDF file to download'
          },
          pdf_base64: {
            type: 'string',
            description: 'Base64-encoded PDF data (use this OR pdf_url, not both)'
          }
        },
        required: %w[filename]
      },
      annotations: {
        readOnlyHint: true,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: true
      }
    }.freeze

    def call
      authorize!(:create, Template)

      pdf_data = fetch_pdf_data
      return render_tool_error('Provide either pdf_url or pdf_base64') unless pdf_data

      doc = Pdfium::Document.open_bytes(pdf_data)
      page_count = doc.page_count
      pages_to_render = [page_count, MAX_PAGES].min

      content = []
      content << { type: 'text', text: "Document: #{mcp_params['filename']} (#{page_count} pages)" }

      pages_to_render.times do |i|
        page = doc.get_page(i)
        bytes, width, height = page.render_to_bitmap(width: RENDER_WIDTH)
        page.close

        image = Vips::Image.new_from_memory_copy(bytes, width, height, 4, :uchar)
        jpeg_data = image.write_to_buffer('.jpg', Q: JPEG_QUALITY)

        content << {
          type: 'image',
          data: Base64.strict_encode64(jpeg_data),
          mimeType: 'image/jpeg'
        }
        content << { type: 'text', text: "Page #{i + 1} of #{page_count}" }
      end

      if page_count > MAX_PAGES
        content << { type: 'text', text: "Note: Only first #{MAX_PAGES} of #{page_count} pages rendered." }
      end

      render_tool_content(content)
    ensure
      doc&.close
    end

    private

    def fetch_pdf_data
      if mcp_params['pdf_url'].present?
        DownloadUtils.call(mcp_params['pdf_url']).body
      elsif mcp_params['pdf_base64'].present?
        Base64.decode64(mcp_params['pdf_base64'])
      end
    end
  end
end
