class Current < ActiveSupport::CurrentAttributes
  attribute :session, default: {}
  attribute :user,
            :administrator,
            :role,
            :author,
            :date_after_time_travel,
            :date_before_time_travel

  def user=(user)
    super
    self.administrator = user&.user
    self.role = ::User::ROLES[administrator.role.to_sym] if administrator
    self.author = user
  end

  # Falls back to the system when no user is authenticated
  # (e.g. in scheduled jobs, rake tasks, seeds, console)
  # def author = super || Events::SystemAuthor.new
end
