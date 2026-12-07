# frozen_string_literal: true

module Account
  ##
  # Sets a user's date of birth. Underage users additionally need to confirm
  # that a legal guardian consents, just as on the registration form.
  class BirthDateForm
    include ActiveModel::Model
    include ActiveModel::Attributes

    attribute :born_at, :date
    attribute :guardian_consent, :boolean

    validates :born_at, presence: true
    validates :guardian_consent, acceptance: {allow_nil: false}, if: :underage?

    def initialize(user:, **attributes)
      @user = user
      attributes = {born_at: user.born_at, guardian_consent: user.guardian_consent?} if attributes.empty?

      super(**attributes)
    end

    def underage?
      AccountService::AgeOfConsent.underage?(born_at)
    end

    def save
      return false unless valid?

      @user.update!(born_at:, guardian_consent: underage?)
    end
  end
end
