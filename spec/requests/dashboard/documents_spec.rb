# frozen_string_literal: true

require 'spec_helper'

describe 'Dashboard: Documents: Index', type: :request do
  subject(:show_certificates) { get '/dashboard/documents' }

  let(:page) { Capybara.string(response.body) }
  let(:user) { create(:'account_service/user', preferences:) }
  let(:user_id) { user.id }
  let(:preferences) { {} }
  let(:authenticate) { true }

  before { sign_in(user:) if authenticate }

  it 'shows an empty state without any course enrollments' do
    show_certificates
    expect(response.body).to include 'My certificates'
    expect(response.body).to include 'There are no certificates available yet.'
  end

  it 'shows a date of birth preference switch' do
    show_certificates
    expect(page).to have_field('Show date of birth on my certificates', checked: false)
  end

  context 'with date of birth preference' do
    let(:preferences) { {'records.show_birthdate' => 'true'} }

    it 'shows a date of birth preference switch' do
      show_certificates
      expect(page).to have_field('Show date of birth on my certificates', checked: true)
    end
  end

  context 'with course enrollments' do
    let(:course) do
      create(:course, course_code: 'my-course', title: 'My Awesome Course', records_released: true, cop_enabled: true, roa_enabled: true)
    end
    let(:enrollment) { create(:enrollment, course:, user_id:) }

    before { enrollment }

    context 'when a user has not achieved any certificate' do
      it 'does not show any certificates' do
        show_certificates
        expect(page).to have_text('My certificates')
        expect(page).to have_text('There are no certificates available yet.')
        expect(page).to have_no_text('My Awesome Course')
        expect(page).to have_no_button('Certificate')
        expect(page).to have_no_button('Confirmation of Participation')
        expect(page).to have_no_button('Verified Certificate')
      end
    end

    context 'when a user has achieved a CoP for a course' do
      before do
        create(:'course_service/course_progress', course:, user_id:, points_percentage_fpoints: 0)
        create(:certificate_template, :cop, course:)
        create(:certificate_template, :roa, course:)
      end

      it "shows a 'Confirmation of Participation' download link & a disabled RoA button" do
        show_certificates
        expect(page).to have_text('My certificates')
        expect(page).to have_text('My Awesome Course')
        expect(page).to have_text('(my-course)')
        expect(page).to have_no_button('Confirmation of Participation')
        expect(page).to have_link('Confirmation of Participation',
          href: "/certificate/render?course_id=#{course.id}&type=ConfirmationOfParticipation")
        expect(page).to have_button('Certificate', disabled: true)
        expect(page).to have_no_button('Verified Certificate')
      end
    end

    context 'when a user has unenrolled from the course but has achieved a certificate' do
      let(:enrollment) { create(:enrollment, :deleted, course:, user_id:) }

      before do
        create(:'course_service/course_progress', course:, user_id:, points_percentage_fpoints: 0)
        create(:certificate_template, :cop, course:)
      end

      it "still shows a 'Confirmation of Participation' download link" do
        show_certificates
        expect(page).to have_text('My certificates')
        expect(page).to have_text('My Awesome Course')
        expect(page).to have_text('(my-course)')
        expect(page).to have_no_button('Confirmation of Participation')
        expect(page).to have_link('Confirmation of Participation',
          href: "/certificate/render?course_id=#{course.id}&type=ConfirmationOfParticipation")
        expect(page).to have_no_button('Certificate')
        expect(page).to have_no_button('Verified Certificate')
      end
    end

    context 'when a user has finished a course with RoA' do
      before do
        create(:'course_service/course_progress', course:, user_id:)
        create(:certificate_template, :roa, course:)
        create(:certificate_template, :cop, course:)
      end

      it "shows a 'Certificate' download link" do
        show_certificates
        expect(page).to have_text('My certificates')
        expect(page).to have_text('My Awesome Course')
        expect(page).to have_text('(my-course)')
        expect(page).to have_no_button('Confirmation of Participation')
        expect(page).to have_link('Confirmation of Participation',
          href: "/certificate/render?course_id=#{course.id}&type=ConfirmationOfParticipation")
        expect(page).to have_no_button('Certificate')
        expect(page).to have_link('Certificate',
          href: "/certificate/render?course_id=#{course.id}&type=RecordOfAchievement")
        expect(page).to have_no_button('Verified Certificate')
      end
    end
  end

  context 'as anonymous user' do
    let(:authenticate) { false }

    it 'redirects to the login page' do
      show_certificates
      expect(request).to redirect_to 'http://www.example.com/sessions/new'
    end
  end
end
