# frozen_string_literal: true

module Ergane
  class ArgumentDefinition
    attr_reader :name, :type, :description, :required, :default

    # +required+ defaults to nil, meaning "derive from the run signature";
    # pass true/false to force it.
    #
    # There is deliberately no way to declare an argument "literal" here. A positional whose
    # value may begin with a dash is handled by the POSIX `--` separator at the point of USE
    # (see Concerns::OptionHandling#parse_options), because the caller knows and a declaration
    # only guesses -- and a declaration exempts the argument forever, including from the typos
    # the check exists to catch.
    def initialize(name, type = String, description: nil, required: nil, default: nil)
      @name = name.to_sym
      @type = type
      @description = description
      @required = required
      @default = default
    end
  end
end
