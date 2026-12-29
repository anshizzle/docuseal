# frozen_string_literal: true

class SendTestWebhookRequestJob
  include Sidekiq::Job

  sidekiq_options retry: 0

  USER_AGENT = 'ThinkSys E-Sign Webhook'

  HttpsError = Class.new(StandardError)
  LocalhostError = Class.new(StandardError)

  def perform(params = {})
    submitter = Submitter.find_by(id: params['submitter_id'])

    return unless submitter

    webhook_url = WebhookUrl.find_by(id: params['webhook_url_id'])

    return unless webhook_url

    body_json = {
      event_type: 'form.completed',
      timestamp: Time.current.iso8601,
      data: Submitters::SerializeForWebhook.call(submitter)
    }.to_json

    Faraday.post(webhook_url.url, body_json,
                 'Content-Type' => 'application/json',
                 'User-Agent' => USER_AGENT,
                 'X-Tsesign-Signature' => WebhookUrls::Signatures.sign(webhook_url.hmac_secret, body: body_json),
                 **webhook_url.secret.to_h)
  end
end
