# frozen_string_literal: true

require 'spec_helper'

describe Account::ChangePassword, type: :operation do
  subject(:operation) { described_class.call(current_user, params) }

  let(:user) { create(:'account_service/user', password: 'old_secret') }
  let!(:current_session) { create(:'account_service/session', user:) }
  let(:current_user) { CurrentUser::User.new(session: current_session, context_id: 'root') }
  let!(:other_sessions) { create_list(:'account_service/session', 3, user:) }
  let!(:other_user_sessions) { create_list(:'account_service/session', 2) }
  let(:params) do
    {
      old_password: 'old_secret',
      new_password: 'new_secret',
      password_confirmation: 'new_secret',
    }
  end

  it { is_expected.to be_success }

  it 'does not start an additional session for the old password check' do
    expect(AccountService::Session).not_to receive(:create!)

    operation
  end

  it 'sets the new password' do
    operation

    expect(user.reload.authenticate('new_secret')).to eq(user)
  end

  it "removes all of the user's sessions except for the current one" do
    expect { operation }.to change(AccountService::Session, :count).from(6).to(3)

    expect(current_session.reload).not_to be_destroyed
    other_sessions.each do |s|
      expect { s.reload }.to raise_error(ActiveRecord::RecordNotFound)
    end
    expect(other_user_sessions.map(&:reload)).to all be_persisted
  end

  context 'when the old password is not correct' do
    let(:params) { super().merge(old_password: 'incorrect') }

    it 'errors' do
      expect(operation).to be_error

      expect(
        operation.on {|result| result.error(&:message) }
      ).to include 'Did you forget your password?'
    end

    it 'does not try to change the password' do
      expect { operation }.not_to change { user.reload.password_digest }
    end
  end

  context 'when the new password was not confirmed correctly' do
    let(:params) { super().merge(password_confirmation: 'typo') }

    it 'errors' do
      expect(operation).to be_error

      expect(
        operation.on {|result| result.error(&:message) }
      ).to eq 'Please make sure that "New password" and the "Password confirmation" are identical.'
    end

    it 'does not try to change the password' do
      expect { operation }.not_to change { user.reload.password_digest }
    end
  end

  context 'when the new password is not accepted by xi-account' do
    let(:params) { super().merge(new_password: 'abc', password_confirmation: 'abc') }

    it 'errors' do
      expect(operation).to be_error

      expect(
        operation.on {|result| result.error(&:message) }
      ).to include 'Saving your new password failed'
    end
  end
end
