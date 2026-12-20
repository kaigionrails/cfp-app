require 'rails_helper'

RSpec.describe 'Profiles', type: :request do
  describe 'PATCH /profile' do
    let(:user) { create(:user) }

    before { sign_in user }

    context 'when the user has submitted proposals' do
      let(:event) { create(:event) }
      let(:event2) { create(:event) }
      let(:proposal) { create(:proposal_with_track, event: event) }
      let(:proposal2) { create(:proposal_with_track, event: event2) }
      let(:speaker) {
        create(:speaker, user: user, event: event, speaker_name: 'old name', speaker_email: 'old@example.invalid', bio: 'old bio')
      }
      let(:speaker2) { # current event but not updated speaker
        create(:speaker, event: event, speaker_name: 'no effort speaker', speaker_email: 'old2@example.invalid', bio: 'old bio2')
      }
      let(:speaker3) { # not current event speaker
        create(:speaker, user: user, event: event2, speaker_name: 'old name', speaker_email: 'old@example.invalid', bio: 'old bio')
      }

      before do
        proposal.speakers << [speaker, speaker2]
        proposal2.speakers << speaker3
        # Visiting the event page makes it the current event of the session
        get event_path(event.slug)
      end

      it "updates the user's speaker records of the current event" do
        patch profile_path, params: {user: {bio: 'new bio', name: 'new name', email: 'new@example.invalid'}}

        expect(response).to have_http_status(:found)
        expect(proposal.speakers.find_by!(user_id: user.id).bio).to eq('new bio')
        expect(speaker.reload.speaker_email).to eq('new@example.invalid')
        expect(speaker.speaker_name).to eq('new name')
        expect(speaker2.reload.speaker_name).to eq('no effort speaker')
        expect(speaker3.reload.bio).to eq('old bio') # did not update not current event proposal speaker
      end
    end
  end
end
