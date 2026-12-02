module RuboCop
  module Cop
    module Custom
      # Checks for an event author being passed around, stored or defined
      # instead of being read from `Current.author`.
      #
      # The author is set once where a request or job starts (`Current.user=`,
      # `Current.author=` or `Current.set(author:) { ... }`). Passing it
      # explicitly lets a caller record an event against someone other than
      # the actor, and spreads plumbing through every layer.
      #
      # @example
      #   # bad
      #   Teachers::Defer.new(teacher:, author: current_user).defer!
      #   def initialize(teacher:, author:)
      #   attr_reader :author
      #   delegate :author, to: :wizard
      #   def author = Events::SystemAuthor.new
      #
      #   # good
      #   Teachers::Defer.new(teacher:).defer!
      #   heading = "Updated by admin" if Current.author.dfe_user?
      #   Current.set(author: Events::AppropriateBodyBatchAuthor.new(...)) { ... }
      class CurrentAuthor < Base
        MSG_ARGUMENT = "Do not pass `author:`. Read `Current.author` where it's needed."
        MSG_PARAMETER = "Do not accept an `author` argument. Read `Current.author` instead."
        MSG_ACCESSOR = "Do not store or delegate `author`. Read `Current.author` instead."
        MSG_METHOD = "Do not define an `author` method. Read `Current.author` instead."

        ACCESSOR_METHODS = %i[attr_reader attr_writer attr_accessor attribute delegate].freeze

        # @!method author_keyword?(node)
        def_node_matcher :author_keyword?, "(pair (sym :author) _)"

        # @!method author_parameters(node)
        def_node_search :author_parameters, "({arg optarg kwarg kwoptarg} :author ...)"

        def on_send(node)
          return if allowed_receiver?(node)

          check_keyword_arguments(node)
          check_accessors(node)
        end
        alias_method :on_csend, :on_send

        def on_def(node)
          add_offense(node.loc.name, message: MSG_METHOD) if node.method?(:author)

          author_parameters(node.arguments).each do |parameter|
            add_offense(parameter, message: MSG_PARAMETER)
          end
        end
        alias_method :on_defs, :on_def

      private

        def check_keyword_arguments(node)
          node.arguments.select(&:hash_type?).flat_map(&:pairs).each do |pair|
            add_offense(pair, message: MSG_ARGUMENT) if author_keyword?(pair)
          end
        end

        def check_accessors(node)
          return unless node.receiver.nil? && ACCESSOR_METHODS.include?(node.method_name)

          node.arguments.each do |argument|
            add_offense(argument, message: MSG_ACCESSOR) if argument.sym_type? && argument.value == :author
          end
        end

        def allowed_receiver?(node)
          receiver = node.receiver
          receiver&.const_type? && Array(cop_config["AllowedReceivers"]).include?(receiver.const_name)
        end
      end
    end
  end
end
