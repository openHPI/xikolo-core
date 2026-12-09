# frozen_string_literal: true

require 'spec_helper'

describe 'Home: Courses: Index', type: :request do
  subject(:request) do
    get '/learn', headers:, params:
  end

  let(:headers) { {} }
  let(:page) { Capybara.string(response.body) }
  let(:params) { {} }
  let(:cluster) { create(:cluster, :visible, id: 'topic') }
  let(:classifier) { create(:classifier, cluster:, title: 'Databases') }

  let!(:hidden_course) do
    create(:course, title: 'Course 4', placement: [],
      start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1))
  end
  let!(:channel_course) do
    create(:course, :with_channel, title: 'A course with channel',
      start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1))
  end

  before do
    create(:course, title: 'Course 1', abstract: 'Active course not in a channel',
      start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1))
    create(:course, title: 'Course 2', published: true, lang: 'de',
      start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1))
    create(:course, title: 'Course 3', deleted: 'true', lang: 'de',
      start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1))
    create(:course, title: 'A course with classifier',
      start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1)).tap do |c|
      c.classifiers << classifier
    end
  end

  shared_examples 'ajax request' do
    context 'as an ajax request' do
      let(:headers) { super().merge('X-Requested-With': 'XMLHttpRequest') }
      let(:params) { super().merge(page: 2) }

      # rubocop:disable-next FactoryBot/ExcessiveCreateList
      before do
        # On page 1 are 'Course 1', 'Course 2', 'A course with classifier', 'A course with channel', and:
        create_list(:course, 8, title: 'Self-paced course on page 1', published: true,
          start_date: DateTime.new(2015, 11, 1), end_date: DateTime.new(2015, 12, 1))

        create_list(:course, 12, title: 'Self-paced course on page 2', published: true,
          start_date: DateTime.new(2016, 11, 1), end_date: DateTime.new(2016, 12, 1))
        create_list(:course, 12, title: 'Self-paced course on page 3', published: true,
          start_date: DateTime.new(2017, 11, 1), end_date: DateTime.new(2017, 12, 1))
      end

      it 'renders the courses partial for page 2 with 12 self-paced courses' do
        request
        expect(response.headers['X-Total-Pages']).to eq '3'
        expect(response.headers['X-Current-Page']).to eq '2'

        expect(response).to render_template partial: '_courses'

        expect(page).to have_text 'Self-paced course on page 2', count: 12

        expect(page).to have_no_text 'Self-paced course on page 1'
        expect(page).to have_no_text 'Self-paced course on page 3'
        expect(page).to have_no_text 'Course 1'
        expect(page).to have_no_text 'Course 2'
        expect(page).to have_no_text 'A course with channel'
        expect(page).to have_no_text 'A course with classifier'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
      end
    end
  end

  context 'when sorting the catalog' do
    let(:course_titles) { page.all('#course-list__content h3').map {|heading| heading.text.strip } }

    before do
      earlier_course = create(:course, :active, title: 'Earlier course', start_date: 1.week.ago)
      create(:course, :active, title: 'Later course')
      create(:course, :active, title: 'Unscheduled course', start_date: nil, end_date: nil)
      create(:course, :active, title: 'Draft course', published: false)
      popular_course = create(:course, :self_paced, title: 'Popular self-paced course', enrollment_delta: 1)

      create(:enrollment, course: earlier_course)
      create(:enrollment, :deleted, course: popular_course)
    end

    it 'selects Standard and keeps the chronological order by default' do
      request

      expect(page).to have_select 'Sort by', selected: 'Standard'
      expect(page).to have_text 'Happening now'
      expect(course_titles.first(2)).to eq ['Earlier course', 'Later course']
    end

    context 'with Popular selected' do
      let(:params) { super().merge(sort: 'popular') }

      it 'ranks the visible catalog by adjusted enrollment totals' do
        request

        expect(page).to have_select 'Sort by', selected: 'Popular'
        expect(page).to have_no_text 'Happening now'
        expect(course_titles.first(2)).to eq ['Popular self-paced course', 'Earlier course']
        expect(course_titles & ['Course 3', 'Course 4', 'Draft course', 'Unscheduled course']).to be_empty
      end
    end
  end

  context 'as anonymous user' do
    it_behaves_like 'ajax request'

    it 'lists all public courses' do
      request
      expect(response).to have_http_status :ok
      expect(response).to render_template :index

      expect(page).to have_text 'Course 1'
      expect(page).to have_text 'Course 2'
      expect(page).to have_text 'A course with channel'
      expect(page).to have_text 'A course with classifier'
      expect(page).to have_no_text 'Course 3'
      expect(page).to have_no_text 'Course 4'
    end

    context 'when Shorts are selected' do
      let(:params) { super().merge(course_format: 'shorts', q: 'Short EN', topic: 'Databases') }
      let(:course) { create(:course, :active) }

      before do
        create(:'course_service/short', course:, status: 'active', bunny_video_id: 'matching-video')
        create(:'course_service/short', course:, status: 'active', bunny_video_id: 'other-video',
          title_translations: {en: 'A different video'})
        restricted_course = create(:course, :active, groups: %w[group.1])
        create(:'course_service/short', course: restricted_course, status: 'active', bunny_video_id: 'restricted-video')
        allow(BunnySignedURL).to receive(:new).and_return(instance_double(BunnySignedURL,
          call: {thumbnail: 'https://video.example.com/thumbnail.jpg'}))
      end

      it 'shows the matching Short with search and reset controls' do
        request

        expect(page.find_link('Shorts')['aria-current']).to eq('page')
        expect(page).to have_button 'Play video', count: 1, enable_aria_label: true
        expect(page).to have_field 'What would you like to learn?', with: 'Short EN'
        expect(page).to have_no_select 'Topic'
        expect(page).to have_no_select 'Sort by'
        expect(page).to have_link 'Reset all filters', href: courses_path
      end
    end

    context 'when the params contain an invalid null type' do
      let(:params) do
        super().merge(q: "\u0000")
      end

      it 'ignores the invalid param and successfully renders the page' do
        request
        expect(response).to have_http_status :ok
        expect(response).to render_template :index
      end

      it 'returns all public courses' do
        request
        expect(page).to have_text 'Course 1'
        expect(page).to have_text 'Course 2'
        expect(page).to have_text 'A course with channel'
        expect(page).to have_text 'A course with classifier'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
      end
    end
  end

  context 'as logged in user' do
    let(:headers) { {} }
    let(:user) { create(:'account_service/user') }

    before { sign_in(user:) }

    it_behaves_like 'ajax request'

    it 'lists all public courses' do
      request
      expect(response).to have_http_status :ok
      expect(response).to render_template :index

      expect(page).to have_text 'Course 1'
      expect(page).to have_text 'Course 2'
      expect(page).to have_text 'A course with channel'
      expect(page).to have_text 'A course with classifier'
      expect(page).to have_no_text 'Course 3'
      expect(page).to have_no_text 'Course 4'
    end

    context 'when enrolled in a hidden course' do
      before do
        create(:enrollment, user_id: user.id, course_id: hidden_course.id)
      end

      it 'does not list that hidden course' do
        request

        expect(page).to have_text 'Course 1'
        expect(page).to have_text 'Course 2'
        expect(page).to have_text 'A course with channel'
        expect(page).to have_text 'A course with classifier'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
      end
    end

    context 'when filtered by text search query' do
      let(:params) { super().merge(q: 'channel') }

      it 'lists only courses matching that query (e.g. in title or abstract)' do
        skip 'Search reindexing of courses does not yet happen in xi-web'

        request

        expect(page).to have_text 'Course 1'
        expect(page).to have_text 'A course with channel'
        expect(page).to have_no_text 'Course 2'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
        expect(page).to have_no_text 'A course with classifier'
      end
    end

    context 'when filtered by channel code' do
      let(:params) { super().merge(channel: channel_course.channels.first.code) }

      it 'lists only courses belonging to that channel' do
        request

        expect(page).to have_text 'A course with channel'
        expect(page).to have_no_text 'Course 1'
        expect(page).to have_no_text 'Course 2'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
        expect(page).to have_no_text 'A course with classifier'
      end
    end

    context 'when filtered by classifier' do
      let(:params) { super().merge(topic: 'Databases') }

      it 'lists only courses with that classifier' do
        request

        expect(page).to have_text 'A course with classifier'
        expect(page).to have_no_text 'Course 1'
        expect(page).to have_no_text 'Course 2'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
        expect(page).to have_no_text 'A course with channel'
      end

      context 'when the classifier belongs to an invisible cluster' do
        let(:cluster) { create(:cluster, :invisible, id: 'topic') }

        it 'lists only courses with that classifier' do
          request

          expect(page).to have_text 'A course with classifier'
          expect(page).to have_no_text 'Course 1'
          expect(page).to have_no_text 'Course 2'
          expect(page).to have_no_text 'Course 3'
          expect(page).to have_no_text 'Course 4'
          expect(page).to have_no_text 'A course with channel'
        end
      end
    end

    context 'when filtered by channel and classifier' do
      let(:params) { super().merge(channel: channel_course.channels.first.code, topic: 'Databases') }

      before { channel_course.classifiers << classifier }

      it 'lists only courses that fulfill both criteria' do
        request

        expect(page).to have_text 'A course with channel'
        expect(page).to have_no_text 'Course 1'
        expect(page).to have_no_text 'Course 2'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
        expect(page).to have_no_text 'A course with classifier'
      end
    end

    context 'when filtered by language' do
      let(:params) { super().merge(lang: 'de') }

      it 'lists only matching courses' do
        request

        expect(page).to have_no_text 'Course 1'
        expect(page).to have_text 'Course 2' # MATCH!
        expect(page).to have_no_text 'Course 3' # Match, but deleted
        expect(page).to have_no_text 'Course 4'
        expect(page).to have_no_text 'A course with channel'
        expect(page).to have_no_text 'A course with classifier'
      end
    end

    context 'when filtered by format' do
      let(:params) { super().merge(course_format: 'workshop') }

      before do
        create(:course, title: 'A Workshop', course_format: 'workshop')
        create(:course, :active, title: 'Unscheduled workshop', course_format: 'workshop', start_date: nil, end_date: nil)
      end

      it 'lists only matching courses' do
        request

        expect(page).to have_text 'A Workshop'
        expect(page).to have_no_text 'Unscheduled workshop'
        expect(page).to have_text I18n.t(:'components.filter_bar.filter.results_count', count: 1)
        expect(page).to have_no_text 'Course 1'
        expect(page).to have_no_text 'Course 2'
        expect(page).to have_no_text 'Course 3'
        expect(page).to have_no_text 'Course 4'
        expect(page).to have_no_text 'A course with channel'
        expect(page).to have_no_text 'A course with classifier'
      end
    end

    context 'when filtered by an invalid format' do
      let(:params) { super().merge(course_format: 'garbage') }

      it 'ignores values not matching the course_format enum' do
        request

        expect(response).to have_http_status :ok
        expect(page).to have_text 'Course 1'
      end
    end
  end

  describe 'course card layout' do
    before { allow(Home::CourseCard).to receive(:new).and_call_original }

    it 'renders the grid layout by default' do
      request

      expect(page).to have_css('a[aria-current="true"]', text: 'Grid view')
      expect(page).to have_link('List view', href: '/learn?layout=list')
      expect(page).to have_no_field('layout', type: :hidden)
      expect(Home::CourseCard).to have_received(:new).with(anything, hash_including(layout: :grid)).at_least(:once)
      expect(Home::CourseCard).not_to have_received(:new).with(anything, hash_including(layout: :list))
    end

    context 'with the list layout chosen' do
      let(:params) { super().merge(layout: 'list') }

      it 'renders the course cards as a list' do
        request

        expect(page).to have_css('a[aria-current="true"]', text: 'List view')
        expect(Home::CourseCard).to have_received(:new).with(anything, hash_including(layout: :list)).at_least(:once)
        expect(Home::CourseCard).not_to have_received(:new).with(anything, hash_including(layout: :grid))
      end

      context 'with filters applied' do
        let(:params) { super().merge(lang: 'en', sort: 'popular') }

        it 'keeps the filters when switching back to the grid' do
          request

          expect(page).to have_link('Grid view', href: '/learn?lang=en&sort=popular')
        end

        it 'keeps the layout when filtering, searching or resetting the filters' do
          request

          expect(page).to have_field('layout', type: :hidden, with: 'list')
          expect(page).to have_link('Reset all filters', href: '/learn?layout=list&sort=popular')
        end
      end

      context 'as an ajax request for more courses' do
        let(:headers) { {'X-Requested-With': 'XMLHttpRequest'} }
        let(:params) { super().merge(page: 1) }

        it 'renders the loaded course cards as a list too' do
          request

          expect(Home::CourseCard).to have_received(:new).with(anything, hash_including(layout: :list)).at_least(:once)
        end
      end
    end

    context 'with an unknown layout' do
      let(:params) { super().merge(layout: 'table') }

      it 'falls back to the grid layout' do
        request

        expect(page).to have_css('a[aria-current="true"]', text: 'Grid view')
        expect(Home::CourseCard).not_to have_received(:new).with(anything, hash_including(layout: :list))
      end
    end

    context 'with Shorts selected' do
      let(:params) { {course_format: 'shorts'} }

      it 'does not offer the layout toggle' do
        request

        expect(page).to have_no_css('[aria-label="Layout"]')
      end
    end
  end
end
