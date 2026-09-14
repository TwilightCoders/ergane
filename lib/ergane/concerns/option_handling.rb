# frozen_string_literal: true

module Ergane
  module Concerns
    module OptionHandling
      def self.included(base)
        base.extend(ClassMethods)
      end

      module ClassMethods
        def option_definitions
          @option_definitions ||= {}
        end

        def argument_definitions
          @argument_definitions ||= []
        end

        def build_default_options
          option_definitions.each_with_object({}) do |(name, defn), hash|
            hash[name] = defn.default_value
          end
        end

        def build_option_parser(store)
          ::OptionParser.new do |parser|
            option_definitions.each_value do |defn|
              defn.attach(parser, store)
            end
          end
        end
      end

      private

      # `--` ENDS OPTION PARSING. Everything after it is literal text.
      #
      # This is the POSIX convention every CLI already implements, and it is the answer to
      # "this positional may legitimately begin with a dash" -- `send <name> -- -v` means the
      # two characters, not a flag. It is stated PER INVOCATION by the person who knows, which
      # is why it beats any per-command or per-argument declaration: a declaration has to guess
      # in advance which arguments might someday receive dash-leading text, and it exempts them
      # forever, including from the typos it was supposed to catch.
      #
      # `order_recognized!` deliberately leaves unrecognized tokens alone, `--` among them, so
      # it is consumed here. The index is remembered rather than the token kept: positionals are
      # matched by index, and a `--` left in the list would occupy an argument's slot.
      def parse_options(argv)
        sep = argv.index('--')
        literal = sep ? argv[(sep + 1)..] || [] : []
        head = sep ? argv[0...sep] : argv

        parser = self.class.build_option_parser(@options)
        parser.order_recognized!(head)

        # Split BEFORE parsing rather than after: the separator's job is to end option
        # parsing, so the tail must never be offered to the parser at all. Index is taken
        # from where the parsed head ends, because option removal shifts positions.
        @literal_from = head.length if sep
        head.concat(literal)
      end
    end
  end
end
