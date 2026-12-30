# frozen_string_literal: true

module AccountConfigs
  REMINDER_DURATIONS = {
    'one_hour' => '1 hour',
    'two_hours' => '2 hours',
    'four_hours' => '4 hours',
    'eight_hours' => '8 hours',
    'twelve_hours' => '12 hours',
    'twenty_four_hours' => '24 hours',
    'two_days' => '2 days',
    'three_days' => '3 days',
    'four_days' => '4 days',
    'five_days' => '5 days',
    'six_days' => '6 days',
    'seven_days' => '7 days',
    'eight_days' => '8 days',
    'fifteen_days' => '15 days',
    'twenty_one_days' => '21 days',
    'thirty_days' => '30 days'
  }.freeze

  module_function

  def find_or_initialize_for_key(account, key)
    find_for_account(account, key) ||
      account.account_configs.new(key:, value: default_value_for(key))
  end

  def default_value_for(key)
    case key
    when 'submitter_invitation_email'
      { 'subject' => I18n.t(:you_are_invited_to_sign_a_document),
        'body' => I18n.t(:submitter_invitation_email_sign_body) }
    when 'submitter_view_invitation_email'
      { 'subject' => I18n.t(:you_are_invited_to_view_a_document),
        'body' => I18n.t(:submitter_invitation_email_view_body) }
    when 'submitter_invitation_reminder_email'
      { 'subject' => I18n.t(:you_are_invited_to_sign_a_document),
        'body' => I18n.t(:submitter_invitation_email_sign_body) }
    when 'submitter_completed_email'
      { 'subject' => I18n.t(:template_name_has_been_completed_by_submitters),
        'body' => I18n.t(:submitter_completed_email_body) }
    when 'submitter_documents_copy_email'
      { 'subject' => I18n.t(:your_document_copy),
        'body' => I18n.t(:submitter_documents_copy_email_body) }
    else
      {}
    end
  end

  def find_for_account(account, key)
    configs = account.account_configs.find_by(key:)

    configs ||= Account.order(:id).first.account_configs.find_by(key:)

    configs
  end
end
