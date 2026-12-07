# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Items: Create', type: :request do
  subject(:create_item) do
    post "/learn/#{course['course_code']}/sections/#{section['id']}/items",
      params:
  end

  let(:course) { create(:course, course_code: 'example') }
  let(:section) { create(:section, course:) }
  let(:params) { {} }

  context 'for anonymous user' do
    it 'redirects to login page' do
      create_item
      expect(response).to redirect_to 'http://www.example.com/sessions/new'
    end
  end

  context 'for logged-in user' do
    let(:user) { create(:'account_service/user') }
    let(:permissions) { %w[course.content.access course.content.edit] }

    before do
      sign_in(user:)
      role = create(:'account_service/role', permissions:)
      create(:'account_service/grant', principal: user, role:)
    end

    context 'with insufficient content editor permissions' do
      let(:permissions) { [] }

      it 'redirects to root' do
        create_item
        expect(response).to redirect_to '/'
      end
    end

    context 'for richtext item' do
      let(:richtext_params) { {text: 'Richtext text', course_id: course['id']} }
      let(:item) do
        build(:'course:item', content_type: 'CourseService::Richtext', open_mode: false)
      end
      let(:params) do
        {
          xikolo_course_item: {
            title: item['title'],
            content_type: item['content_type'],
          },
          richtext: richtext_params,
        }
      end

      context 'with valid params' do
        it 'creates the item and its content resource' do
          expect { create_item }
            .to change(CourseService::Richtext, :count).from(0).to(1)
            .and change(CourseService::Item, :count).from(0).to(1)
          expect(PinboardService::ImplicitTag.exists?(course_id: course.id, name: CourseService::Item.last.id)).to be true
          expect(response).to redirect_to "/learn/#{course['course_code']}/sections"
        end
      end

      context 'with an error while persisting the content resource' do
        context 'with a rejected file in the text' do
          before do
            stub_request(
              :head,
              "#{test_s3_host}/xikolo-uploads/" \
              'uploads/b5f99337-224f-40f5-aa82-44ee8b272579/foo_bar.jpg'
            ).and_return(
              status: 200,
              headers: {
                'X-Amz-Meta-Xikolo-Purpose' => 'course_richtext',
                'X-Amz-Meta-Xikolo-State' => 'rejected',
              }
            )
          end

          let(:richtext_params) do
            {
              text: 'Richtext with an invalid upload upload://b5f99337-224f-40f5-aa82-44ee8b272579/foo_bar.jpg',
              course_id: course['id'],
            }
          end

          it 're-renders the creation form and displays an error message for the file upload' do
            expect { create_item }.not_to change(CourseService::Richtext, :count)
            expect(course.items).to be_empty
            expect(response).to render_template(:new)
            expect(response.body).to have_css('.has-error', text: 'Your file upload has been rejected due to policy violations.')
            expect(flash[:error]).to include('Something went wrong while creating this item.')
            expect(response.body).to include('upload://b5f99337-224f-40f5-aa82-44ee8b272579/foo_bar.jpg')
          end
        end

        context 'with a missing text attribute' do
          let(:richtext_params) { {course_id: course['id']} }

          it 're-renders the creation form' do
            expect { create_item }.not_to change(CourseService::Richtext, :count)
            expect(course.items).to be_empty
            expect(response).to render_template(:new)
            expect(response.body).to have_css('.has-error', text: "The text can't be blank.")
            expect(flash[:error]).to include('Something went wrong while creating this item.')
          end
        end
      end
    end

    context 'for video items' do
      let(:item) { build(:'course:item', :video, open_mode: false, content_id: nil) }
      let!(:stream) { create(:stream) }
      let(:description) { 'This is the video description.' }
      let(:video_params) do
        {video_video: {
          description:,
          lecturer_stream_id: stream.id,
        }}
      end
      let(:params) do
        {
          xikolo_course_item: {
            title: item['title'],
            content_type: item['content_type'],
          },
        }.merge(video_params)
      end

      it 'creates the video item' do
        expect { create_item }
          .to change(Video::Video, :count).from(0).to(1)
          .and change(CourseService::Item, :count).from(0).to(1)
      end

      it "sets the video's title to the item's title" do
        create_item
        expect(Video::Video.first.title).to eq item['title']
      end

      context 'with invalid video params' do
        let(:video_params) do
          {video_video: {
            description: 'This is the description', # None of the streams are provided
          }}
        end

        it 're-renders the creation form' do
          expect { create_item }.not_to change(Video::Video, :count).from(0)
          expect(course.items).to be_empty
          expect(response).to render_template :new
          expect(response.body).to include 'We found some errors. Please review your form input.'
          expect(response.body).to have_css('.has-error', text: 'At least one of these streams is required. Please add a pip, a lecturer or a slides stream')
          expect(response.body).to include 'This is the description'
        end
      end

      context 'with an error while persisting the video resource' do
        context 'with a rejected file in the description' do
          before do
            stub_request(
              :head,
              "#{test_s3_host}/xikolo-uploads/" \
              'uploads/b5f99337-224f-40f5-aa82-44ee8b272579/foo_bar.jpg'
            ).and_return(
              status: 200,
              headers: {
                'X-Amz-Meta-Xikolo-Purpose' => 'video_description',
                'X-Amz-Meta-Xikolo-State' => 'rejected',
              }
            )
          end

          let(:video_params) do
            {video_video: {
              description: 'upload://b5f99337-224f-40f5-aa82-44ee8b272579/foo_bar.jpg',
            }}
          end

          it 're-renders the creation form' do
            expect { create_item }.not_to change(Video::Video, :count).from(0)
            expect(course.items).to be_empty
            expect(response).to render_template :new
            expect(response.body).to include 'We found some errors. Please review your form input.'
            expect(response.body).to have_css('.has-error', text: 'Your file upload has been rejected due to policy violations.')
            expect(response.body).to include 'upload://b5f99337-224f-40f5-aa82-44ee8b272579/foo_bar.jpg'
          end
        end

        context 'with a rejected file among the additional files' do
          let(:upload_id) { 'b5f99337-224f-40f5-aa82-44ee8b272579' }
          let(:video_params) do
            {video_video: {
              lecturer_stream_id: stream.id,
              reading_material_upload_id: upload_id,
              description: 'This is a description',
            }}
          end

          before do
            stub_request(
              :head,
              "#{test_s3_host}/xikolo-uploads/" \
              'uploads/b5f99337-224f-40f5-aa82-44ee8b272579/reading_material.pdf'
            ).and_return(
              status: 200,
              headers: {
                'X-Amz-Meta-Xikolo-Purpose' => 'video_reading_material',
                'X-Amz-Meta-Xikolo-State' => 'rejected',
              }
            )
            stub_request(:get,
              "#{test_s3_host}/xikolo-uploads?list-type=2&" \
              "prefix=uploads/#{upload_id}")
              .to_return(
                status: 200,
                headers: {'Content-Type' => 'Content-Type: application/xml'},
                body: <<~XML)
                  <?xml version="1.0" encoding="UTF-8"?>
                  <ListBucketResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">
                    <Name>xikolo-uploads</Name>
                    <Prefix>uploads/#{upload_id}</Prefix>
                    <IsTruncated>false</IsTruncated>
                    <Contents>
                      <Key>uploads/#{upload_id}/reading_material.pdf</Key>
                      <LastModified>2018-08-02T13:27:56.768Z</LastModified>
                      <ETag>&#34;d41d8cd98f00b204e9800998ecf8427e&#34;</ETag>
                    </Contents>
                  </ListBucketResult>
                XML
          end

          it 're-renders the creation form' do
            expect { create_item }.not_to change(Video::Video, :count).from(0)
            expect(course.items).to be_empty
            expect(response).to render_template :new
            expect(response.body).to include 'We found some errors. Please review your form input.'
            expect(response.body).to have_css('.has-error', text: 'Your file upload could not be stored.')
            expect(response.body).to include 'This is a description'
          end
        end

        # Invalid subtitles are covered in operation/video/store_spec
      end

      context 'with an error while persisting the item resource' do
        let(:params) do
          # NOTE: the item's title is reused for the video content resource,
          # so it can't be used to force an item-only validation failure here.
          original = super()
          original.merge(xikolo_course_item: original[:xikolo_course_item].merge(max_points: -1))
        end

        it 'redirects to the item new view' do
          create_item
          expect(response).to have_http_status(:unprocessable_content)
          expect(response).to render_template :new
          expect(flash[:error]).to be_present
        end
      end

      context 'with an additional file upload via URI' do
        let(:upload_id) { SecureRandom.uuid }
        let(:file_name) { 'new_reading_material.pdf' }
        let(:reading_material_uri) { "upload://#{upload_id}/#{file_name}" }
        let(:store_stub_url) { %r{#{test_s3_host}/xikolo-video/videos/[0-9a-zA-Z]+/[0-9a-zA-Z]+/new_reading_material.pdf} }

        let(:video_params) do
          {video_video: {
            lecturer_stream_id: stream.id,
            reading_material_uri:,
            description:,
          }}
        end
        let(:params) do
          {
            xikolo_course_item: {
              title: item['title'],
              content_type: item['content_type'],
            },
          }.merge(video_params)
        end
        let(:store_stub) do
          stub_request(:put,
            %r{#{test_s3_host}/xikolo-video/videos/[0-9a-zA-Z]+/[0-9a-zA-Z]+/new_reading_material.pdf})
            .to_return(
              status: 200,
              headers: {'Content-Type' => 'application/xml'},
              body: <<~XML)
                <CopyObjectResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">
                  <LastModified>2018-08-02T15:42:36.430Z</LastModified>
                  <ETag>&#34;d41d8cd98f00b204e9800998ecf8427e&#34;</ETag>
                </CopyObjectResult>
              XML
        end

        before do
          stub_request(
            :head,
            "#{test_s3_host}/xikolo-uploads/uploads/#{upload_id}/new_reading_material.pdf"
          ).to_return(
            status: 200,
            headers: {
              'Content-Type' => 'inode/x-empty',
              'X-Amz-Meta-Xikolo-Purpose' => 'video_material',
              'X-Amz-Meta-Xikolo-State' => 'accepted',
            }
          )
          stub_request(:head, store_stub_url).and_return(status: 404)
          store_stub
        end

        it 'creates the video item' do
          expect { create_item }
            .to change(Video::Video, :count).from(0).to(1)
            .and change(CourseService::Item, :count).from(0).to(1)
          expect(store_stub).to have_been_requested.once
        end
      end
    end

    context 'for quiz items' do
      let(:title) { 'Quiz item' }
      let(:time_limit_seconds) { 600 }
      let(:params) do
        {
          xikolo_course_item: {
            title:,
            content_type: 'QuizService::Quiz',
            exercise_type: 'selftest',
          },
          xikolo_quiz_quiz: {
            instructions: 'These are the quiz instructions.',
            allowed_attempts: 1,
            time_limit_seconds:,
          },
        }
      end

      it 'creates the quiz and item and redirects to the item editor' do
        expect { create_item }
          .to change(QuizService::Quiz, :count).by(1)
          .and change(CourseService::Item, :count).by(1)

        item = section.items.sole
        expect(item.content).to have_attributes(instructions: 'These are the quiz instructions.', time_limit_seconds: 600)
        expect(PinboardService::ImplicitTag.exists?(course_id: course.id, name: item.id)).to be true
        expect(response).to redirect_to(
          edit_course_section_item_path(course_id: course.course_code, section_id: section.id, id: item.id)
        )
      end

      context 'with an invalid quiz time limit' do
        let(:time_limit_seconds) { 0 }

        it 're-renders the form without saving an item or a quiz' do
          expect { create_item }.not_to change(QuizService::Quiz, :count)
          expect(section.items).to be_empty
          expect(response).to have_http_status(:unprocessable_content)
          expect(response).to render_template(:new)
        end
      end

      context 'with an invalid item title' do
        let(:title) { '' }

        it 'removes the newly created quiz and re-renders the form' do
          expect { create_item }.not_to change(QuizService::Quiz, :count)
          expect(section.items).to be_empty
          expect(response).to have_http_status(:unprocessable_content)
          expect(response).to render_template(:new)
          expect(flash[:error]).to be_present
        end
      end
    end

    context 'for LTI exercise items' do
      let(:item) do
        build(:'course:item', content_type: 'Lti::Exercise', open_mode: false)
      end
      let(:params) do
        {
          xikolo_course_item: {
            title: item['title'],
            content_type: item['content_type'],
          },
          lti_exercise: {
            instructions: 'These are the LTI instructions.',
            lti_provider_id: SecureRandom.uuid,
          },
        }
      end

      it 'creates the item and its content resource' do
        expect { create_item }
          .to change(Lti::Exercise, :count).from(0).to(1)
          .and change(CourseService::Item, :count).from(0).to(1)
        expect(Lti::Exercise.first).to match an_object_having_attributes(
          lti_provider_id: params[:lti_exercise][:lti_provider_id]
        )
        expect(Lti::Exercise.first.instructions.to_s).to eq params[:lti_exercise][:instructions]

        expect(CourseService::Item.last).to have_attributes(
          title: params[:xikolo_course_item][:title],
          content_type: params[:xikolo_course_item][:content_type],
          content_id: Lti::Exercise.first.id,
          section_id: section['id']
        )
        expect(PinboardService::ImplicitTag.exists?(course_id: course.id, name: CourseService::Item.last.id)).to be true

        expect(response).to redirect_to "/learn/#{course['course_code']}/sections"
      end

      context 'with invalid attributes for the content resource' do
        let(:params) do
          super().merge(lti_exercise: {
            instructions: 'These are the LTI instructions.',
            lti_provider_id: nil,
          })
        end

        it 're-renders the creation form' do
          expect { create_item }.not_to change(Lti::Exercise, :count).from(0)

          expect(course.items).to be_empty

          expect(response).to render_template :new
        end

        it 'shows validation message' do
          create_item

          expect(response.body).to include('can&#39;t be blank')
        end
      end

      context 'with error while persisting the item resource' do
        let(:params) do
          original = super()
          original.merge(xikolo_course_item: original[:xikolo_course_item].merge(title: ''))
        end

        it 'rolls back the content creation' do
          expect { create_item }.not_to change(Lti::Exercise, :count).from(0)

          expect(response).to have_http_status(:unprocessable_content)
          expect(response).to render_template :new
          expect(flash[:error]).to be_present
        end
      end
    end
  end
end
