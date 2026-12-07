# frozen_string_literal: true

require 'spec_helper'

describe Home::GoController, type: :controller do
  describe 'links' do
    describe 'GET #redirect' do
      subject(:action) { get :redirect, params: }

      let(:params) { {url:, checksum:} }
      let(:url) { 'http://www.google.de' }
      let(:checksum) { Xikolo::Common::Tracking::ExternalLink.new(url).checksum }

      it 'redirects to provided URL' do
        expect(action).to redirect_to url
      end

      context 'with invalid checksum' do
        let(:checksum) { '1234' }

        it { is_expected.to have_http_status :forbidden }
      end
    end
  end
end
