# frozen_string_literal: true

RSpec.describe "OptionParser#order_recognized!" do
  it "parses recognized options" do
    parser = OptionParser.new
    result = {}
    parser.on("--verbose") { result[:verbose] = true }

    args = ["--verbose", "command"]
    parser.order_recognized!(args)

    expect(result[:verbose]).to be true
    expect(args).to eq(["command"])
  end

  it "leaves unrecognized options in args" do
    parser = OptionParser.new
    parser.on("--verbose") { }

    args = ["--unknown", "--verbose", "command"]
    parser.order_recognized!(args)

    expect(args).to include("--unknown")
    expect(args).to include("command")
  end

  it "handles no options" do
    parser = OptionParser.new
    args = ["deploy", "staging"]
    parser.order_recognized!(args)

    expect(args).to eq(["deploy", "staging"])
  end

  it "handles mixed recognized and unrecognized" do
    parser = OptionParser.new
    result = {}
    parser.on("--env VALUE") { |v| result[:env] = v }

    args = ["--env", "prod", "--debug", "deploy"]
    parser.order_recognized!(args)

    expect(result[:env]).to eq("prod")
    expect(args).to include("--debug")
    expect(args).to include("deploy")
  end

  # `order!` STOPS at `--`, consuming it and leaving the rest in args as operands. This method
  # ended in `args.replace(leftover)` with +leftover+ holding only what order! had YIELDED, so
  # that remainder was discarded: every operand after a `--` vanished without a word.
  describe "the -- separator" do
    let(:parser) { OptionParser.new { |o| o.on("--choose VAL") {} } }

    it "keeps the operands after --, which used to be silently dropped" do
      args = %w[sess -- -v]
      parser.order_recognized!(args)
      expect(args).to eq(%w[sess -v])
    end

    it "keeps MULTIPLE operands after --" do
      args = %w[sess -- -a -b -c]
      parser.order_recognized!(args)
      expect(args).to eq(%w[sess -a -b -c])
    end

    it "still consumes the separator itself" do
      args = %w[sess -- x]
      parser.order_recognized!(args)
      expect(args).not_to include("--")
    end

    it "parses options that came before the separator" do
      chosen = nil
      p2 = OptionParser.new { |o| o.on("--choose VAL") { |v| chosen = v } }
      args = %w[--choose pick sess -- -v]
      p2.order_recognized!(args)
      expect(chosen).to eq("pick")
      expect(args).to eq(%w[sess -v])
    end
  end
end
