# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: ChannelsOrder: Update', type: :request do
  let(:update_channels_order) { post '/admin/channels/order', params: }
  let(:params) { {} }
  let(:user) { create(:'account_service/user', :admin) }

  context 'with permission' do
    let(:channels) { create_list(:'course_service/channel', 3) }

    before { sign_in(user:) }

    context 'valid params' do
      let(:params) do
        {
          positions: channels.reverse.map(&:id),
        }
      end

      it 'updates the channel positions' do
        update_channels_order
        expect(channels.map {|channel| channel.reload.position }).to eq [3, 2, 1]
        expect(flash[:success].first).to eq 'The channel order has been updated.'
        expect(update_channels_order).to redirect_to admin_channels_url
      end
    end

    context 'invalid params' do
      let(:params) do
        {
          data: channels.reverse.map(&:id),
        }
      end

      it 'leaves the channel order alone' do
        expect { update_channels_order }.not_to change { channels.map {|channel| channel.reload.position } }
        expect(flash[:error].first).to include 'Something went wrong.'
        expect(update_channels_order).to redirect_to admin_channels_url
      end
    end
  end

  context 'without permissions' do
    it 'redirects the user' do
      update_channels_order
      expect(update_channels_order).to redirect_to root_url
    end
  end
end
