# frozen_string_literal: true

require 'spec_helper'

describe 'Dashboard: Profile: Update', type: :request do
  subject(:update_profile) do
    patch '/dashboard/profile',
      params: {xikolo_account_user: params}
  end

  let(:user) { create(:'account_service/user') }
  let(:params) { {} }

  before { sign_in(user:) }

  context 'with the profile feature flipper' do
    let(:features) { {'profile' => 'true'} }

    describe 'update full_name' do
      context 'with valid HTML special chars' do
        let(:params) { {full_name: 'Fest & Flauschig'} }

        it 'preserves the ampersand when updating full name field' do
          expect { update_profile }.to change { user.reload.full_name }.to('Fest & Flauschig')
          expect(flash[:success].first).to eq 'The profile has been updated.'
        end
      end

      context 'with invalid HTML special chars' do
        let(:params) { {full_name: 'Fest / Flauschig'} }

        it 'does not update when a "/" is present in the name' do
          expect { update_profile }.not_to change { user.reload.full_name }
          expect(response).to have_http_status(:unprocessable_content)
          expect(flash[:error].first).to eq 'The profile has not been updated.'
        end
      end

      context 'with additional whitespaces in the beginning or end' do
        let(:params) do
          {
            display_name: '  T. User  ',
          }
        end

        it 'strips whitespaces in names' do
          expect { update_profile }.to change { user.reload.display_name }.to('T. User')
          expect(flash[:success].first).to eq 'The profile has been updated.'
        end
      end
    end
  end

  context 'without the profile feature flipper' do
    before do
      AccountService::Feature.where(name: 'profile').delete_all
    end

    it 'cannot be accessed' do
      expect { update_profile }.to raise_error(AbstractController::ActionNotFound)
    end
  end
end
