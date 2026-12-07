# frozen_string_literal: true

require 'spec_helper'

shared_examples 'an item with a manipulated URL' do
  context "when the item's course and the course in the URL does not match" do
    subject(:show_item) { get "/learn/tatort/items/#{item.id}" }

    let(:other_course) { create(:'course_service/course', course_code: 'tatort') }

    it 'responds with 404 Not Found' do
      expect { show_item }.to raise_error(Status::NotFound)
    end
  end
end

shared_examples 'an inaccessible item' do |error|
  it 'redirects' do
    show_item
    expect(response).to redirect_to redirect_target
    expect(request.flash[:error].first).to eq error if error
  end
end

shared_examples 'an accessible item' do |enrolled: true, quiz: false|
  it 'shows the item' do
    show_item
    expect(response).to have_http_status(:ok)
    expect(response.body).to include item.title
  end

  it 'shows the content of the item', unless: quiz do
    show_item
    expect(response.body).to include type_specific_content
  end

  it 'does not show the content of the item', if: quiz do
    show_item
    expect(response.body).not_to include type_specific_content
  end

  it 'creates a visit', unless: quiz do
    show_item
    expect(CourseService::Visit.exists?(user_id: user.id, item_id: item.id)).to be true
  end

  # The QuizSubmissionController takes care of creating visits for quizzes
  it 'does not create a visit', if: quiz do
    show_item
    expect(CourseService::Visit.exists?(user_id: user.id, item_id: item.id)).to be false
  end

  it 'shows an enrollment notice', if: !enrolled && quiz do
    show_item
    expect(response.body).to include 'You are not enrolled. Please enroll to see this quiz.'
  end

  it 'does not show an enrollment notice', if: enrolled || !quiz do
    show_item
    expect(response.body).not_to include 'You are not enrolled. Please enroll to see this quiz.'
  end
end

shared_examples 'an item with prerequisites' do |quiz: false|
  let(:required_item) { create(:item, content_type: 'CourseService::Richtext') }

  before { item.update!(required_item_ids: [required_item.id]) }

  context 'with unfulfilled prerequisites' do
    it_behaves_like 'an accessible item', quiz: do
      let(:type_specific_content) { 'What is the answer?' }
    end

    it 'lists the unmet requirements' do
      show_item
      expect(response.body).to include required_item.title
      expect(response.body).to include 'Requirements not met'
    end
  end

  context 'with fulfilled prerequisites' do
    before do
      create(:visit, item: required_item, user_id:)
    end

    # Only ungraded quizzes without any prerequisites are started automatically
    it_behaves_like 'a startable quiz' if quiz

    it_behaves_like 'an accessible item', quiz: do
      let(:type_specific_content) { 'What is the answer?' }
    end
  end
end

shared_examples 'a startable quiz' do
  it 'allows to start the quiz' do
    show_item
    expect(response.body).to include 'Start quiz now'
    expect(response.body).not_to include 'Requirements not met'
  end
end

shared_context 'for quizzes' do
  let(:quiz) { create(:'quiz_service/quiz') }
end

describe 'Course: Items: Show', type: :request do
  subject(:show_item) { get "/learn/#{course.course_code}/items/#{item.id}" }

  let(:course) { create(:course, course_code: 'example') }
  let(:section) { create(:section, course:, published: true) }
  let(:item) { create(:item, :richtext, section:, title: 'The Item', open_mode: false) }
  let(:user) { create(:'account_service/user') }

  context 'when the user is anonymous' do
    it_behaves_like 'an inaccessible item', 'Please log in to proceed.' do
      let(:redirect_target) { '/learn/example' }
    end
  end

  context 'when the user is logged in' do
    let(:permissions) { [] }
    let(:user_id) { user.id }

    before do
      sign_in(user:)
      role = create(:'account_service/role', permissions:)
      create(:'account_service/grant', principal: user, role:)
    end

    context 'when the user is not enrolled' do
      it_behaves_like 'an inaccessible item', 'You are not enrolled for this course.' do
        let(:redirect_target) { '/learn/example' }
      end

      context 'with a video item in open mode' do
        let(:item) { create(:item, :video, section:, title: 'The Video', open_mode: true) }

        it_behaves_like 'an accessible item', enrolled: false do
          let(:type_specific_content) { item.content.description.to_s }
        end
      end
    end

    context 'when the user is an admin' do
      let(:permissions) { %w[course.content.access] }

      it 'shows the section title in the item header' do
        show_item

        header = response.parsed_body.at_css('#course-item-header')
        expect(header.text).to include(section.title)
      end

      it_behaves_like 'an item with a manipulated URL'

      it_behaves_like 'an accessible item', enrolled: false do
        let(:type_specific_content) { item.content.text.to_s }
      end

      context 'with a quiz item' do
        let(:item) { create(:item, section:, content: quiz, title: 'The Quiz', exercise_type: 'selftest') }

        include_context 'for quizzes'

        it_behaves_like 'an accessible item', quiz: true, enrolled: false do
          let(:type_specific_content) { 'What is the answer?' }
        end

        context 'when it is unpublished' do
          let(:item) { create(:item, section:, content: quiz, title: 'The Quiz', exercise_type: 'selftest', published: false) }

          it_behaves_like 'an accessible item', quiz: true, enrolled: false do
            let(:type_specific_content) { 'What is the answer?' }
          end
        end
      end

      context 'with an unpublished item' do
        let(:item) { create(:item, :richtext, section:, published: false) }

        it_behaves_like 'an accessible item' do
          let(:type_specific_content) { item.content.text.to_s }
        end
      end
    end

    context 'when the user is enrolled in the course' do
      let(:permissions) { %w[course.content.access.available] }

      it_behaves_like 'an accessible item' do
        let(:type_specific_content) { item.content.text.to_s }
      end

      it_behaves_like 'an item with a manipulated URL'

      context 'with an item scheduled for later' do
        let(:item) { create(:item, :video, section:, start_date: 1.day.from_now) }

        it_behaves_like 'an inaccessible item', nil do
          let(:redirect_target) { "/learn/#{course.id}/resume" }
        end
      end

      context 'with an unpublished item' do
        let(:item) { create(:item, :richtext, section:, title: 'The Item', published: false) }

        it_behaves_like 'an inaccessible item', nil do
          let(:redirect_target) { "/learn/#{course.id}/resume" }
        end
      end

      context 'with a missing item' do
        subject(:show_item) { get "/learn/#{course.course_code}/items/#{generate(:item_id)}" }

        it 'redirects to resume' do
          expect(show_item).to redirect_to course_resume_path course.id
        end
      end

      context 'with a quiz item' do
        let(:item) { create(:item, section:, content: quiz, title: 'The Quiz', exercise_type: 'selftest') }

        include_context 'for quizzes' do
          before { create(:enrollment, course:, user_id:) }
        end

        it 'redirects to the quiz' do
          show_item
          expect(response).to be_redirect
          expect(response.location).to include '/quiz_submission/new'
        end

        context 'with prerequisites' do
          it_behaves_like 'an item with prerequisites', quiz: true
        end

        context 'when the quiz is graded' do
          let(:item) { create(:item, section:, content: quiz, title: 'The Quiz', exercise_type: 'main') }

          it_behaves_like 'a startable quiz'

          it_behaves_like 'an item with prerequisites', quiz: true
        end
      end

      context 'with a video item' do
        let(:item) { create(:item, :video, section:) }

        it 'sets the meta tags properly' do
          show_item
          expect(response.body).to _have_xpath '//title'
          expect(response.body).to _have_xpath "//meta[@property='og:title']"
          expect(response.body).to _have_xpath "//meta[@property='og:image']"
          expect(response.body).to _have_xpath "//meta[@property='og:type']"
          expect(response.body).to _have_xpath "//meta[@property='og:url']"
        end
      end

      context 'with an LTI exercise item' do
        let(:item) { create(:item, :lti_exercise, section:, max_points: 10.5) }

        it_behaves_like 'an accessible item' do
          let(:type_specific_content) { 'Launch exercise tool' }
        end

        context 'when the exercise is graded' do
          let(:lti_gradebook) { create(:lti_gradebook, exercise: item.content, user_id:) }

          before do
            create(:lti_grade, gradebook: lti_gradebook, value: 0.25)
            create(:lti_grade, gradebook: lti_gradebook, value: 0.5)
            create(:lti_grade, gradebook: lti_gradebook, value: 0)
          end

          it 'shows the grading' do
            show_item
            expect(response.body).to include '5.25 of 10.5 points achieved'
          end
        end
      end
    end
  end
end
