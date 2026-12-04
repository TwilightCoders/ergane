# frozen_string_literal: true

module Ergane
  module DSL
    module CommandDSL
      extend Macros

      dsl_value :description, default: ""

      def aliases(*names)
        names.any? ? (@aliases = names.flatten.map(&:to_sym)) : (@aliases || [])
      end

      def option(name, type = nil, short: nil, description: nil, default: nil, required: false, optional: false,
                 repeatable: false)
        option_definitions[name.to_sym] = OptionDefinition.new(
          name, type, short: short, description: description,
          default: default, required: required, optional: optional, repeatable: repeatable
        )
      end

      def flag(name, short: nil, description: nil)
        option(name, nil, short: short, description: description, default: false)
      end

      # Declaring the same argument twice REPLACES it in place rather than
      # appending a second copy. `option` has always been keyed by name (it
      # writes into a Hash); `argument` pushed onto an Array, so any second
      # evaluation of a command's class body -- a Zeitwerk reload, a `load` in a
      # spec -- silently doubled every argument list.
      #
      # That is not cosmetic. Positionals are matched BY INDEX, so a doubled
      # [name, keys] becomes [name, keys, name, keys] and index 2 is a `required:
      # true` argument that no two-word invocation can ever fill: `input sess -abc`
      # started reporting "Missing required argument: <name>" with <name> plainly
      # supplied. It surfaced as an unreproducible test flake (2026-09-14) because
      # it depends on whether something reloaded a command file first.
      def argument(name, type = String, description: nil, required: nil, default: nil)
        defn = ArgumentDefinition.new(
          name, type, description: description, required: required, default: default
        )
        existing = argument_definitions.index { |d| d.name == defn.name }
        existing ? argument_definitions[existing] = defn : argument_definitions << defn
        defn
      end

      def command(name, aliases: [], &block)
        klass = Class.new(command_base_for(name))
        klass.command_name = name.to_sym
        klass.aliases(*aliases) if aliases.any?

        const_name = name.to_s.split("_").map(&:capitalize).join
        const_set(const_name, klass) if const_name.match?(/\A[A-Z]/)

        BlockDSL.new(klass).instance_eval(&block) if block
        klass
      end

      private

      def command_base_for(_name)
        self
      end
    end
  end
end
