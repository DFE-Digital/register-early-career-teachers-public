describe Navigation::Primary, type: :component do
  let(:instance) { Navigation::Primary.new(current_path:, current_user:) }

  let(:current_user) { FactoryBot.build(:dfe_user, role: :admin) }
  let(:current_path) { "/" }
  let(:current_user_type) { nil }

  describe "#govuk_header_arguments" do
    it "sets :service_url to the root path" do
      expect(instance.govuk_header_arguments.fetch(:service_url)).to eql("/")
    end

    it "sets :service_name to 'Register early career teachers'" do
      expect(instance.govuk_header_arguments.fetch(:service_name)).to eql("Register early career teachers")
    end

    it "sets :navigation_id to 'register-early-career-teachers-service-navigation-list'" do
      expect(instance.govuk_header_arguments.fetch(:navigation_id)).to eql("register-early-career-teachers-service-navigation-list")
    end

    describe "navigation items" do
      subject do
        instance
          .govuk_header_arguments
          .fetch(:navigation_items)
          .map { |item| item.values_at(:text, :href) }
          .to_h
      end

      context "when logged in as a dfe_staff_user" do
        let(:current_path) { "/admin" }

        let(:expected_admin_visible_items) do
          {
            "Teachers" => "/admin/teachers",
            "Schools" => "/admin/schools",
            "Organisations" => "/admin/organisations"
          }
        end

        let(:expected_user_manager_visible_items) do
          {
            **expected_admin_visible_items,
            "Users" => "/admin/users"
          }
        end

        let(:expected_finance_visible_items) do
          {
            **expected_admin_visible_items,
            "Finance" => "/admin/finance",
            "Users" => "/admin/users"
          }
        end

        let(:expected_product_team_visible_items) do
          {
            **expected_finance_visible_items,
            "API clients" => "/admin/api-clients",
            "Tools" => "/admin/tools"
          }
        end

        context "when the user is a regular admin" do
          let(:current_user) { FactoryBot.build(:dfe_user, role: :admin) }

          it { is_expected.to eql(expected_admin_visible_items) }
        end

        context "when the user is a user manager" do
          let(:current_user) { FactoryBot.build(:dfe_user, role: :user_manager) }

          it { is_expected.to eql(expected_user_manager_visible_items) }
        end

        context "when the user is a finance manager" do
          let(:current_user) { FactoryBot.build(:dfe_user, role: :finance) }

          it { is_expected.to eql(expected_finance_visible_items) }
        end

        context "when the user is a product team member" do
          let(:current_user) { FactoryBot.build(:dfe_user, role: :product_team) }

          it { is_expected.to eql(expected_product_team_visible_items) }
        end
      end

      context "when logged in as a school user" do
        let(:current_path) { "/school/home/ects" }
        let(:current_user) { FactoryBot.build(:school_user, :at_random_school) }
        let(:expected_visible_items) do
          { "ECTs" => "/school/home/ects", "Mentors" => "/school/home/mentors", "Induction tutor" => "/school/home/induction-tutor" }
        end

        it { is_expected.to eql(expected_visible_items) }
      end

      context "when logged in as a DfE staff user but impersonating a school user" do
        let(:school) { FactoryBot.create(:school) }
        let(:school_user) { FactoryBot.create(:user) }
        let(:current_path) { "/school/home/ects" }
        let(:current_user) { FactoryBot.build(:dfe_user_impersonating_school_user, email: school_user.email, school_urn: school.urn) }
        let(:expected_visible_items) do
          { "ECTs" => "/school/home/ects", "Mentors" => "/school/home/mentors", "Induction tutor" => "/school/home/induction-tutor" }
        end

        it { is_expected.to eql(expected_visible_items) }
      end

      context "when logged in as an appropriate body user" do
        let(:current_path) { "/appropriate-body/teachers" }
        let(:current_user) { FactoryBot.build(:appropriate_body_user, :at_random_appropriate_body) }

        it { is_expected.to eql({ "Manage data access" => "/appropriate-body/authorizations" }) }
      end

      context "when logged in as a DfE staff user but impersonating an appropriate body user" do
        let(:appropriate_body_period) { FactoryBot.create(:appropriate_body_period) }
        let(:appropriate_body_user) { FactoryBot.create(:user) }
        let(:current_path) { "/appropriate-body/teachers" }
        let(:current_user) do
          FactoryBot.build(
            :dfe_user_impersonating_appropriate_body_user,
            email: appropriate_body_user.email,
            appropriate_body_period_id: appropriate_body_period.id
          )
        end

        it { is_expected.to eql({ "Manage data access" => "/appropriate-body/authorizations" }) }
      end

      context "when looking at the API guidance" do
        let(:current_path) { "/api/docs/training/guidance" }
        let(:expected_visible_items) do
          {
            "Home" => "/api/docs/training/guidance",
            "Swagger API documentation" => "/api/docs/training/v3",
            "Release notes" => "/api/docs/training/guidance/release-notes",
            "Guidance" => "/api/docs/training/guidance/guidance-for-lead-providers"
          }
        end

        it { is_expected.to eql(expected_visible_items) }
      end

      context "when looking at the Training API v3 documentation" do
        let(:current_path) { "/api/docs/training/v3" }
        let(:expected_visible_items) do
          {
            "Home" => "/api/docs/training/guidance",
            "Swagger API documentation" => "/api/docs/training/v3",
            "Release notes" => "/api/docs/training/guidance/release-notes",
            "Guidance" => "/api/docs/training/guidance/guidance-for-lead-providers"
          }
        end

        it { is_expected.to eql(expected_visible_items) }
      end

      context "when looking at the Training API v4 documentation" do
        let(:current_path) { "/api/docs/training/v4" }

        let(:expected_visible_items) do
          {
            "Home" => "/api/docs",
            "Authorisation" => "/api/docs/authorisation",
            "Hello API" => "/api/docs/hello",
            "Training API" => "/api/docs/training/v4",
            "Induction API" => "/api/docs/induction/v1"
          }
        end

        it { is_expected.to eql(expected_visible_items) }

        context "when the training API feature flag is false", with_feature_flags: { enable_training_api: false } do
          let(:expected_visible_items) do
            {
              "Home" => "/api/docs",
              "Authorisation" => "/api/docs/authorisation",
              "Hello API" => "/api/docs/hello",
              "Induction API" => "/api/docs/induction/v1"
            }
          end

          it { is_expected.to eql(expected_visible_items) }
        end
      end

      describe "Areas and sections" do
        describe "appropriate_body_user" do
          subject { instance.send(:items_by_area).fetch(:appropriate_body_user) }

          it "has the correct nodes and paths" do
            expect(subject).to eql(
              [
                { text: "Manage data access", href: "/appropriate-body/authorizations", active_when: "/appropriate-body/authorizations" }
              ]
            )
          end
        end

        describe "dfe_staff_user" do
          subject { instance.send(:items_by_area).fetch(:dfe_staff_user) }

          it "has the correct nodes and paths" do
            expect(subject).to eql(
              [
                { text: "Teachers", href: "/admin/teachers", active_when: "/admin/teachers" },
                { text: "Schools", href: "/admin/schools", active_when: "/admin/schools" },
                { text: "Organisations", href: "/admin/organisations", active_when: "/admin/organisations" },
                { text: "Finance", href: "/admin/finance", active_when: "/admin/finance", if: :can_see_finance? },
                { text: "Users", href: "/admin/users", active_when: "/admin/users", if: :can_manage_users? },
                { text: "API clients", href: "/admin/api-clients", active_when: "/admin/api-clients", if: :can_manage_api_clients? },
                { text: "Tools", href: "/admin/tools", active_when: "/admin/tools", if: :can_see_tools? }
              ]
            )
          end
        end

        describe "school_user" do
          subject { instance.send(:items_by_area).fetch(:school_user) }

          it "has the correct nodes and paths" do
            expect(subject).to eql(
              [
                { text: "ECTs", href: "/school/home/ects", active_when: "/school/ects" },
                { text: "Mentors", href: "/school/home/mentors", active_when: "/school/mentors" },
                { text: "Induction tutor", href: "/school/home/induction-tutor", active_when: "/school/induction-tutor" },
              ]
            )
          end
        end

        describe "api guidance" do
          subject { instance.send(:items_by_area).fetch(:training_api_documentation) }

          it "has the correct nodes and paths" do
            expect(subject).to eql(
              [
                { text: "Home", href: "/api/docs/training/guidance" },
                { text: "Swagger API documentation", href: "/api/docs/training/v3", active_when: "/api/docs/training/v3" },
                { text: "Release notes", href: "/api/docs/training/guidance/release-notes", active_when: "/api/docs/training/guidance/release-notes" },
                { text: "Guidance", href: "/api/docs/training/guidance/guidance-for-lead-providers", active_when: "/api/docs/training/guidance/guidance-for-lead-providers" },
              ]
            )
          end
        end

        describe "api documentation" do
          subject { instance.send(:items_by_area).fetch(:api_documentation) }

          it "has the correct nodes and paths" do
            expect(subject).to eq(
              [
                { text: "Home", href: "/api/docs" },
                { text: "Authorisation", href: "/api/docs/authorisation", active_when: "/api/docs/authorisation" },
                { text: "Hello API", href: "/api/docs/hello", active_when: "/api/docs/hello" },
                { text: "Training API", href: "/api/docs/training/v4", active_when: "/api/docs/training/v4", if: :training_api_enabled? },
                { text: "Induction API", href: "/api/docs/induction/v1", active_when: "/api/docs/induction/v1" },
              ]
            )
          end
        end
      end
    end

    describe "inverting the colours" do
      subject { Navigation::Primary.new(current_path:, current_user:, **inverse_kwarg).govuk_header_arguments.fetch(:inverse) }

      context "by default" do
        let(:inverse_kwarg) { {} }

        it { is_expected.to be(false) }
      end

      context "when true" do
        let(:inverse_kwarg) { { inverse: true } }

        it { is_expected.to be(true) }
      end

      context "when false" do
        let(:inverse_kwarg) { { inverse: false } }

        it { is_expected.to be(false) }
      end
    end
  end
end
