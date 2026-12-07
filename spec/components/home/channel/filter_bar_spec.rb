# frozen_string_literal: true

require 'spec_helper'

describe Home::Channel::FilterBar, type: :component do
  subject(:rendered) do
    with_request_url request_url do
      render_inline described_class.new(user:)
    end
  end

  let(:request_url) { "/channels/#{channel.code}" }
  let(:user) { CurrentUser::AnonymousUser.new(context_id: 'root') }
  let(:channel) { create(:'course_service/channel', code: 'the-channel') }

  before do
    xi_config <<~YML
      course_languages: [de, en]
    YML
  end

  describe 'language filter' do
    it 'shows all available course languages' do
      expect(rendered).to have_select 'Language', text: "All\nEnglish (English)\nGerman (Deutsch)"
    end
  end

  describe 'format filter' do
    context 'with learning units in several formats in the channel' do
      before do
        channel.courses << create(:course, :active, course_format: 'course')
        channel.courses << create(:course, :active, course_format: 'workshop')
      end

      it 'lists formats that have at least one learning unit in the channel' do
        expect(rendered).to have_link 'Courses'
        expect(rendered).to have_link 'Workshops', href: "/channels/#{channel.code}?course_format=workshop#channel-courses"
      end

      context 'with a selected format, search, and sort order' do
        let(:request_url) { "/channels/#{channel.code}?course_format=workshop&q=ruby&sort=popular" }

        it 'keeps the search and sort order when switching format' do
          expect(rendered).to have_select 'Sort by', selected: 'Popular'
          expect(rendered).to have_field 'course_format', type: 'hidden', with: 'workshop'
          expect(rendered).to have_link 'Courses',
            href: "/channels/#{channel.code}?course_format=course&q=ruby&sort=popular#channel-courses"
          expect(rendered).to have_link 'Reset all filters', href: "/channels/#{channel.code}?sort=popular#channel-courses"
        end
      end
    end

    context 'with only one format available in the channel' do
      before { channel.courses << create(:course, :active, course_format: 'course') }

      it 'does not show the format filter' do
        expect(rendered).to have_no_link 'All learning offers'
      end
    end

    context 'with formats only on courses outside the channel' do
      before do
        channel.courses << create(:course, :active, course_format: 'course')
        # Belongs to no channel, so its format must not be counted.
        create(:course, :active, course_format: 'workshop')
      end

      it 'only counts learning units within the channel' do
        expect(rendered).to have_no_link 'All learning offers'
      end
    end
  end

  describe '(custom) category filter' do
    before do
      invisible_category = create(:cluster, :invisible, translations: {en: 'Invisible'})
      create(:classifier, cluster: invisible_category, title: 'not_shown', translations: {en: 'Not shown'})
      visible_category = create(:cluster, :visible, translations: {en: 'Topic'})
      create(:classifier, cluster: visible_category, title: 'advanced_learner', translations: {en: 'Advanced'})
    end

    it 'lists the visible categories with localized tags' do
      expect(rendered).to have_select 'Topic', text: "All\nAdvanced"
      expect(rendered).to have_no_select 'Invisible'
    end
  end
end
