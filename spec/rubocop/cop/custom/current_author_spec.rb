require "rubocop"
require "rubocop/rspec/support"
require_relative "../../../../.rubocop/cop/custom/current_author"

RSpec.describe RuboCop::Cop::Custom::CurrentAuthor, :config do
  include RuboCop::RSpec::ExpectOffense

  # Parse the way the project does (`TargetRubyVersion: 4.0` uses Prism), so
  # keyword arguments have the same node types here as when linting the app.
  # Rubocop expects a float for the version.
  let(:ruby_version) do
    File.read(".ruby-version").chomp.split(".").first(2).join(".").to_f
  end
  let(:parser_engine) { :parser_prism }
  let(:cop_config) { { "AllowedReceivers" => %w[Current] } }

  describe "passing an `author:` keyword argument" do
    it "flags a call without a receiver" do
      expect_offense(<<~RUBY)
        record_event!(author: current_user)
                      ^^^^^^^^^^^^^^^^^^^^ Do not pass `author:`. Read `Current.author` where it's needed.
      RUBY
    end

    it "flags a call on a constant" do
      expect_offense(<<~RUBY)
        Teachers::Defer.new(teacher:, author: current_user).defer!
                                      ^^^^^^^^^^^^^^^^^^^^ Do not pass `author:`. Read `Current.author` where it's needed.
      RUBY
    end

    it "flags shorthand keyword syntax" do
      expect_offense(<<~RUBY)
        service.call(author:)
                     ^^^^^^^ Do not pass `author:`. Read `Current.author` where it's needed.
      RUBY
    end

    it "flags a safe navigation call" do
      expect_offense(<<~RUBY)
        service&.call(author: current_user)
                      ^^^^^^^^^^^^^^^^^^^^ Do not pass `author:`. Read `Current.author` where it's needed.
      RUBY
    end

    it "does not flag other author_* keywords" do
      expect_no_offenses(<<~RUBY)
        Event.new(author_email: "author@example.com", author_name: "An Author", author_type: "system")
      RUBY
    end
  end

  describe "accepting an `author` parameter" do
    it "flags a required keyword argument" do
      expect_offense(<<~RUBY)
        def initialize(teacher:, author:)
                                 ^^^^^^^ Do not accept an `author` argument. Read `Current.author` instead.
        end
      RUBY
    end

    it "flags an optional keyword argument on a class method" do
      expect_offense(<<~RUBY)
        def self.build(author: Events::SystemAuthor.new)
                       ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not accept an `author` argument. Read `Current.author` instead.
        end
      RUBY
    end

    it "flags an optional positional argument" do
      expect_offense(<<~RUBY)
        def call(author = nil)
                 ^^^^^^^^^^^^ Do not accept an `author` argument. Read `Current.author` instead.
        end
      RUBY
    end

    it "flags a required positional argument" do
      expect_offense(<<~RUBY)
        def call(teacher, author)
                          ^^^^^^ Do not accept an `author` argument. Read `Current.author` instead.
        end
      RUBY
    end

    it "does not flag other parameter names" do
      expect_no_offenses(<<~RUBY)
        def initialize(author_email:, author_name:)
        end
      RUBY
    end
  end

  describe "defining an `author` method" do
    it "flags an instance method" do
      expect_offense(<<~RUBY)
        def author = Events::SystemAuthor.new
            ^^^^^^ Do not define an `author` method. Read `Current.author` instead.
      RUBY
    end

    it "flags a class method" do
      expect_offense(<<~RUBY)
        def self.author
                 ^^^^^^ Do not define an `author` method. Read `Current.author` instead.
        end
      RUBY
    end

    it "does not flag methods that only start with author" do
      expect_no_offenses(<<~RUBY)
        def author_attributes
        end
      RUBY
    end
  end

  describe "storing or delegating `author`" do
    %i[attr_reader attr_writer attr_accessor attribute].each do |method_name|
      it "flags #{method_name}" do
        expect_offense(<<~RUBY, method_name:)
          %{method_name} :teacher, :author
          _{method_name}           ^^^^^^^ Do not store or delegate `author`. Read `Current.author` instead.
        RUBY
      end
    end

    it "flags delegate" do
      expect_offense(<<~RUBY)
        delegate :author, to: :wizard
                 ^^^^^^^ Do not store or delegate `author`. Read `Current.author` instead.
      RUBY
    end

    it "does not flag the Event association or delegating to it" do
      expect_no_offenses(<<~RUBY)
        belongs_to :author, class_name: "User"
        has_many :authored_events, class_name: "Event", inverse_of: :author
        delegate :name, to: :author
      RUBY
    end
  end

  describe "reading the current author" do
    it "does not flag reads, local variables or event attributes" do
      expect_no_offenses(<<~RUBY)
        heading = "Updated by admin" if Current.author.dfe_user?
        author = Events::AppropriateBodyBatchAuthor.new(email:, name:, appropriate_body_period_id:, batch_id:)
        Current.set(author:) { run }
        event.author&.name
      RUBY
    end
  end

  describe "allowed receivers" do
    it "allows setting the author on Current" do
      expect_no_offenses(<<~RUBY)
        Current.set(author: Events::SystemAuthor.new) { run }
        ::Current.set(author: Events::SystemAuthor.new) { run }
      RUBY
    end

    it "flags a receiver that only shares a prefix with an allowed one" do
      expect_offense(<<~RUBY)
        CurrentSchool.set(author: current_user)
                          ^^^^^^^^^^^^^^^^^^^^ Do not pass `author:`. Read `Current.author` where it's needed.
      RUBY
    end

    context "when AllowedReceivers is not configured" do
      let(:cop_config) { {} }

      it "flags Current.set" do
        expect_offense(<<~RUBY)
          Current.set(author: x) { run }
                      ^^^^^^^^^ Do not pass `author:`. Read `Current.author` where it's needed.
        RUBY
      end
    end
  end
end
