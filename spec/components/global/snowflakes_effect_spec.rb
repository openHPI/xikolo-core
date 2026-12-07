# frozen_string_literal: true

require 'spec_helper'

describe Global::SnowflakesEffect, type: :component do
  subject(:component) { described_class.new(show_on: ['home/home#index']) }

  before do
    allow(vc_test_controller).to receive_messages(controller_path:, action_name:)
  end

  describe '#render' do
    context 'when on a matching controller action' do
      let(:controller_path) { 'home/home' }
      let(:action_name) { 'index' }

      it 'renders the snow container with snowflakes controller' do
        render_inline(component)
        expect(page).to have_css('#snow-container[aria-hidden="true"]')
        expect(page).to have_css('[data-controller="snowflakes_effect"]')
      end
    end

    context 'when the action does not match' do
      let(:controller_path) { 'home/home' }
      let(:action_name) { 'show' }

      it 'does not render anything' do
        render_inline(component)
        expect(page).to have_no_css('#snow-container')
      end
    end

    context 'when the controller does not match' do
      let(:controller_path) { 'home/courses' }
      let(:action_name) { 'index' }

      it 'does not render anything' do
        render_inline(component)
        expect(page).to have_no_css('#snow-container')
      end
    end
  end
end
