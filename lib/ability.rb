# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    can %i[read create update], Template, Abilities::TemplateConditions.collection(user) do |template|
      Abilities::TemplateConditions.entity(template, user:, ability: 'manage')
    end

    if user.role == User::MEMBER_ROLE
      member_abilities(user)
    else
      admin_abilities(user)
    end

    # Shared abilities for all roles
    can :manage, EncryptedUserConfig, user_id: user.id
    can :manage, UserConfig, user_id: user.id
    can :manage, AccessToken, user_id: user.id
    can :manage, McpToken, user_id: user.id
    can :manage, :mcp

    # Unlock all features for self-hosted installs
    unless Tsesign.multitenant?
      can :manage, :bulk_send
      can :manage, :email_reminders
      can :manage, :resend_all
      can :manage, :event_log_download
      can :manage, :countless
      can :manage, :reply_to
      can :manage, :download_users
      can :manage, :tenants
      can :manage, :tenants_test
      can :manage, :disable_decline
      can :manage, :delegate_form
    end
  end

  private

  def admin_abilities(user)
    can :destroy, Template, account_id: user.account_id
    can :manage, TemplateFolder, account_id: user.account_id
    can :manage, TemplateSharing, template: { account_id: user.account_id }
    can :manage, Submission, account_id: user.account_id
    can :manage, Submitter, account_id: user.account_id
    can :manage, User, account_id: user.account_id
    can :manage, EncryptedConfig, account_id: user.account_id
    can :manage, AccountConfig, account_id: user.account_id
    can :manage, Account, id: user.account_id
    can :manage, WebhookUrl, account_id: user.account_id
  end

  def member_abilities(user)
    can :read, TemplateFolder, account_id: user.account_id
    can %i[create update destroy], TemplateFolder, author_id: user.id
    can %i[read create], Submission, created_by_user_id: user.id
    can %i[read create], Submitter, submission: { created_by_user_id: user.id }
    can %i[read update], User, id: user.id
  end
end
