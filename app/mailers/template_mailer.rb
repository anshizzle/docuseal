# frozen_string_literal: true

class TemplateMailer < ApplicationMailer
  def otp_verification_email(template, email:)
    @current_account = template.account
    @template = template

    @otp_code = OtpChallenges.generate([email.downcase.squish, template.slug].join(':'), purpose: 'form_email_2fa')

    assign_message_metadata('otp_verification_email', template)

    from = default_params[:from]

    mail(to: email, from:, subject: I18n.t('email_verification'))
  end
end
