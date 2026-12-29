# frozen_string_literal: true

module Mcp
  class InviteUserController < McpBaseController
    SCHEMA = {
      name: 'invite_user',
      title: 'Invite User',
      description: 'Invite a new user to the account via email',
      inputSchema: {
        type: 'object',
        properties: {
          email: {
            type: 'string',
            description: 'Email address of the user to invite'
          },
          first_name: {
            type: 'string',
            description: 'First name of the user'
          },
          last_name: {
            type: 'string',
            description: 'Last name of the user'
          },
          role: {
            type: 'string',
            enum: User::ROLES,
            description: 'Role for the invited user (default: member)'
          }
        },
        required: %w[email]
      },
      annotations: {
        readOnlyHint: false,
        destructiveHint: false,
        idempotentHint: false,
        openWorldHint: true
      }
    }.freeze

    def call
      authorize!(:create, User.new(account_id: current_user.account_id))

      return render_tool_error('Only admins can invite users') unless current_user.role == User::ADMIN_ROLE

      email = mcp_params['email'].to_s.strip.downcase
      return render_tool_error('Email is required') if email.blank?
      return render_tool_error('Invalid email format') unless email.match?(User::VALIDATE_EMAIL_REGEXP)

      role = mcp_params['role'].presence || User::MEMBER_ROLE
      return render_tool_error("Invalid role: #{role}") unless User::ROLES.include?(role)

      existing_user = User.find_by(email:, account_id: current_user.account_id)

      if existing_user
        if existing_user.archived_at?
          existing_user.update!(
            first_name: mcp_params['first_name'].presence || existing_user.first_name,
            last_name: mcp_params['last_name'].presence || existing_user.last_name,
            role:,
            archived_at: nil
          )

          UserMailer.invitation_email(existing_user).deliver_later!

          return render_tool_result(id: existing_user.id, email:, role:, status: 'reactivated')
        end

        return render_tool_error('User with this email already exists')
      end

      user = current_user.account.users.new(
        email:,
        first_name: mcp_params['first_name'],
        last_name: mcp_params['last_name'],
        role:,
        password: SecureRandom.hex
      )

      if user.save
        UserMailer.invitation_email(user).deliver_later!

        render_tool_result(id: user.id, email:, role:, status: 'invited')
      else
        render_tool_error(user.errors.full_messages.join(', '))
      end
    end
  end
end
