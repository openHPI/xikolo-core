# frozen_string_literal: true

require 'spec_helper'

describe Home::Course::FilterBar, type: :component do
  subject(:rendered) do
    render_inline described_class.new(user:)
  end

  let(:user) { CurrentUser::AnonymousUser.new(context_id: 'root') }

  before do
    xi_config <<~YML
      course_languages: [de, en]
    YML
  end

  describe 'language filter' do
    context 'with no signed in user' do
      context 'with no http accept languages' do
        it 'shows all available course languages sorted alphabetically' do
          expect(rendered).to have_select 'Language', text: "All\nEnglish (English)\nGerman (Deutsch)"
        end
      end

      context 'with http accept languages' do
        before do
          vc_test_request.env['HTTP_ACCEPT_LANGUAGE'] = 'ru, de'
        end

        it 'brings the http accept languages to the top of the select before a line separator' do
          expect(rendered).to have_select 'Language', text: "All\nGerman (Deutsch)\n──────────\nEnglish (English)"
        end

        it 'does not display http accept languages that are not course languages' do
          expect(rendered).to have_no_text 'Russian (Русский)'
        end

        it 'adds a disabled line separator' do
          expect(rendered).to have_css 'option[value="──────────"][disabled]'
        end
      end

      context 'with regional http accept languages' do
        before do
          vc_test_request.env['HTTP_ACCEPT_LANGUAGE'] = 'de-LI, ru'
        end

        it 'brings the available parent language to the top of the select' do
          expect(rendered).to have_select 'Language', text: "All\nGerman (Deutsch)\n──────────\nEnglish (English)"
        end
      end
    end

    context 'with signed in user' do
      let(:account_user) { create(:'account_service/user', language: :de) }
      let(:session) { create(:'account_service/session', user: account_user) }
      let(:user) { CurrentUser::User.new(session:, context_id: 'root') }

      context 'with no http accept languages' do
        it 'brings the user preferred language to the first position' do
          expect(rendered).to have_select 'Language', text: "All\nGerman (Deutsch)\n──────────\nEnglish (English)"
        end
      end

      context 'with http accept languages' do
        before do
          vc_test_request.env['HTTP_ACCEPT_LANGUAGE'] = 'fr, es'
        end

        it 'puts the available http accept languages right after the user preferred language' do
          expect(rendered).to have_select 'Language', text: "All\nGerman (Deutsch)\n──────────\nEnglish (English)"
        end

        it 'does not display the user preferred language twice if it is also in the accept header' do
          expect(rendered).to have_text 'German (Deutsch)', count: 1
        end

        context 'with all course languages as preferred by the user' do
          before do
            vc_test_request.env['HTTP_ACCEPT_LANGUAGE'] = 'de, en'
          end

          it 'does not display a line separator' do
            expect(rendered).to have_no_selector 'option[value="──────────"][disabled]'
          end
        end
      end
    end
  end

  describe 'format filter' do
    context 'with learning units in several formats' do
      before do
        create(:course, :active, course_format: 'course')
        create(:course, :active, course_format: 'workshop')
        create(:course, :active, course_format: 'project')
      end

      it 'lists formats that have at least one learning unit' do
        expect(rendered).to have_link 'All learning offers'
        expect(rendered).to have_link 'Courses'
        expect(rendered).to have_link 'Workshops'
        expect(rendered).to have_link 'Projects'
      end
    end

    context 'with only some formats available' do
      before do
        create(:course, :active, course_format: 'course')
        create(:course, :active, course_format: 'workshop')
      end

      it 'lists formats that have at least one learning unit' do
        expect(rendered).to have_link 'Workshops'
        expect(rendered).to have_no_link 'Projects'
      end
    end

    context 'with available Shorts and course filters' do
      subject(:rendered) do
        with_request_url('/learn?lang=en&locale=en&q=Ruby&sort=popular') { render_inline described_class.new(user:) }
      end

      before do
        course = create(:course, :active)
        create(:'course_service/short', course:, status: 'active', bunny_video_id: 'video-guid')
      end

      it 'keeps the filters that apply to each format' do
        expect(rendered).to have_link 'Courses', href: '/learn?course_format=course&lang=en&q=Ruby&sort=popular'
        expect(rendered).to have_link 'Shorts', href: '/learn?course_format=shorts&q=Ruby'
        expect(rendered).to have_link 'Reset all filters', href: '/learn?sort=popular'
      end
    end

    context 'with only one format available' do
      before { create(:course, :active, course_format: 'course') }

      it 'does not show the format filter' do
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
