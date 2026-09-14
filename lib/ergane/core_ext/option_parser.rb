# frozen_string_literal: true

class OptionParser
  # Like order!, but leave any unrecognized --switches alone
  # instead of raising InvalidOption.
  #
  # `order!` STOPS at a `--` separator, consuming it and leaving everything after it in
  # +args+ as operands. The original version of this method ended in
  # `args.replace(leftover)` where +leftover+ held only the non-options `order!` had yielded
  # -- so that untouched remainder was thrown away, and every operand after a `--` vanished
  # silently. `send a -- -v` parsed as `send a`.
  #
  # Discovered 2026-09-14 while making `--` the way a caller passes dash-leading text.
  def order_recognized!(args)
    leftover = []
    until args.empty?
      begin
        order!(args) { |nonopt| leftover << nonopt }
        break
      rescue OptionParser::InvalidOption => e
        leftover.concat(e.args)
      end
    end
    # Whatever order! stopped in front of (the tail after a `--`) is still operands.
    args.replace(leftover.concat(args))
  end
end
