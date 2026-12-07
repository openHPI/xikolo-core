# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: TopTalents', type: :request do
  let(:user) { create(:'account_service/user') }

  def sign_in_with_delete_permission(user)
    role = create(:'account_service/role', permissions: ['account.user.delete'])
    create(:'account_service/grant', principal: user, role:)
    sign_in(user:)
  end

  describe '#create' do
    context 'without permission' do
      before { sign_in(user:) }

      it 'redirects to root' do
        post user_top_talents_path(user)
        expect(response).to redirect_to root_url
      end
    end

    context 'with permission' do
      before { sign_in_with_delete_permission(user) }

      it 'marks the user as top talent and redirects back' do
        expect { post user_top_talents_path(user) }
          .to change { user.reload.top_talent? }.from(false).to(true)

        expect(user.top_talent.source).to eq 'admin'
        expect(response).to redirect_to user_path(user.id)
        expect(flash[:success]).to include I18n.t(:'flash.success.user_marked_top_talent')
      end

      it 'raises when the user already has an award' do
        TopTalent.create!(user:, source: 'course')

        expect { post user_top_talents_path(user) }.to raise_error(ActiveRecord::RecordNotUnique)
      end
    end
  end

  describe '#destroy' do
    let!(:award) { TopTalent.create!(user:, source: 'course') }

    context 'without permission' do
      before { sign_in(user:) }

      it 'redirects to root' do
        delete user_top_talents_path(user)
        expect(response).to redirect_to root_url
      end
    end

    context 'with permission' do
      before { sign_in_with_delete_permission(user) }

      it 'removes the award, records the removal and redirects back', :versioning do
        expect { delete user_top_talents_path(user) }.to change { user.reload.top_talent? }.from(true).to(false)

        expect(TopTalent.exists?(award.id)).to be false
        version = award.versions.sole
        expect(version.event).to eq 'destroy'
        expect(version.reify).to have_attributes(user_id: user.id, source: 'course')
        expect(response).to redirect_to user_path(user.id)
        expect(flash[:success]).to include I18n.t(:'flash.success.user_unmarked_top_talent')
      end
    end
  end
end
