# frozen_string_literal: true

require 'spec_helper'

describe Home::HomeController, type: :controller do
  describe '#index' do
    subject(:index) { get :index }

    context 'with news available' do
      before { create(:'news_service/news', :global, :published, show_on_homepage: true) }

      it 'loads published homepage news' do
        expect(index).to have_http_status(:ok)
        expect(assigns(:posts).size).to eq(1)
      end
    end

    context 'without a configured news service' do
      before { Xikolo::Common::API.services.delete(:news) }

      it 'renders the homepage without news' do
        expect(index).to have_http_status(:ok)
        expect(assigns(:posts)).to be_empty
      end
    end
  end
end
