# frozen_string_literal: true

module Ergane
  class ArgumentDefinition
    attr_reader :name, :type, :description, :required, :default, :raw

    # +required+ defaults to nil, meaning "derive from the run signature";
    # pass true/false to force it.
    #
    # +raw+ marks a positional whose value is LITERAL TEXT rather than something
    # the CLI gets to interpret — keystrokes, a message body, a shell fragment.
    # A leading "-" in such a value is data, not a mistyped flag, so a consumer
    # rejecting stray flags must skip this slot. Declaring it per ARGUMENT keeps
    # the exemption as narrow as the truth is: `input <name> <keys>` protects
    # <name> and every extra positional, and excuses only <keys>.
    def initialize(name, type = String, description: nil, required: nil, default: nil, raw: false)
      @name = name.to_sym
      @type = type
      @description = description
      @required = required
      @default = default
      @raw = raw
    end

    def raw? = @raw == true
  end
end
