# frozen_string_literal: true

module Abilities
  module TemplateConditions
    module_function

    def collection(user)
      scope = Template.where(account_id: user.account_id)
      scope = scope.where(author_id: user.id) if user.role == User::MEMBER_ROLE

      scope
    end

    def entity(template, user:, ability: nil)
      return true if template.account_id.blank?

      if user.role == User::MEMBER_ROLE
        return template.account_id == user.account_id && template.author_id == user.id
      end

      return true if template.account_id == user.account_id
      return false unless user.account.linked_account_account
      return false if template.template_sharings.to_a.blank?

      account_ids = [user.account_id, TemplateSharing::ALL_ID]

      template.template_sharings.to_a.any? do |e|
        e.account_id.in?(account_ids) && (ability.nil? || e.ability == 'manage' || e.ability == ability)
      end
    end
  end
end
