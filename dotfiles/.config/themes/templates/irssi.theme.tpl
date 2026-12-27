# Irssi theme generated from the current theme's colors.toml by
# apply-theme.sh (templates/irssi.theme.tpl): written to ~/.irssi/aneks.theme
# on every theme switch, so don't edit that file; edit the template.
#
# Based on irssi's default.theme. The parts that used to borrow terminal
# palette slots and could vanish in some themes (status bars on palette
# blue, dark-grey brackets and separators) use the theme's own colours in
# 24-bit instead (%Z = text, %z = background); everything else is as the
# default. An irssi without 24-bit colour (NixOS's) shows the nearest of 256.

# default foreground color (%N) - -1 is the "default terminal color"
default_color = "-1";

# print timestamp/servertag at the end of line, not at beginning
info_eol = "false";

# these characters are automatically replaced with specified color
# (dark grey by default)
replaces = { "[]=" = "%Z{{ fg1_strip }}$*%n"; };

abstracts = {
  ##
  ## generic
  ##

  # text to insert at the beginning of each non-message line
  line_start = "%Z{{ accent_alt_strip }}-%n!%Z{{ accent_alt_strip }}-%n ";

  # timestamp styling, nothing by default
  timestamp = "$*";

  # any kind of text that needs hilighting, default is to bold
  hilight = "%_$*%_";

  # any kind of error message, default is bright red
  error = "%Z{{ error_strip }}$*%n";

  # channel name is printed
  channel = "%_$*%_";

  # nick is printed
  nick = "%_$*%_";

  # nick host is printed
  nickhost = "[$*]";

  # server name is printed
  server = "%_$*%_";

  # some kind of comment is printed
  comment = "[$*]";

  # reason for something is printed (part, quit, kick, ..)
  reason = "{comment $*}";

  # mode change is printed ([+o nick])
  mode = "{comment $*}";

  ##
  ## channel specific messages
  ##

  # highlighted nick/host is printed (joins)
  channick_hilight = "%C$*%n";
  chanhost_hilight = "{nickhost %c$*%n}";

  # nick/host is printed (parts, quits, etc.)
  channick = "%c$*%n";
  chanhost = "{nickhost $*}";

  # highlighted channel name is printed
  channelhilight = "%c$*%n";

  # ban/ban exception/invite list mask is printed
  ban = "%c$*%n";

  ##
  ## messages
  ##

  # the basic styling of how to print message, $0 = nick mode, $1 = nick
  msgnick = "%Z{{ fg1_strip }}<%n$0$1-%Z{{ fg1_strip }}>%n %|";

  # message from you is printed. "ownnick" specifies the styling of the
  # nick ($0 part in msgnick) and "ownmsgnick" specifies the styling of the
  # whole line.

  # Example1: You want the message text to be green:
  #  ownmsgnick = "{msgnick $0 $1-}%g";
  # Example2.1: You want < and > chars to be yellow:
  #  ownmsgnick = "%Y{msgnick $0 $1-%Y}%n";
  #  (you'll also have to remove <> from replaces list above)
  # Example2.2: But you still want to keep <> grey for other messages:
  #  pubmsgnick = "%Z{{ fg1_strip }}{msgnick $0 $1-%Z{{ fg1_strip }}}%n";
  #  pubmsgmenick = "%Z{{ fg1_strip }}{msgnick $0 $1-%Z{{ fg1_strip }}}%n";
  #  pubmsghinick = "%Z{{ fg1_strip }}{msgnick $1 $0$2-%n%Z{{ fg1_strip }}}%n";
  #  ownprivmsgnick = "%Z{{ fg1_strip }}{msgnick  $*%Z{{ fg1_strip }}}%n";
  #  privmsgnick = "%Z{{ fg1_strip }}{msgnick  %R$*%Z{{ fg1_strip }}}%n";

  # $0 = nick mode, $1 = nick
  ownmsgnick = "{msgnick $0 $1-}";
  ownnick = "%_$*%n";

  # public message in channel, $0 = nick mode, $1 = nick
  pubmsgnick = "{msgnick $0 $1-}";
  pubnick = "%N$*%n";

  # public message in channel meant for me, $0 = nick mode, $1 = nick
  pubmsgmenick = "{msgnick $0 $1-}";
  menick = "%Z{{ accent_strip }}$*%n";

  # public highlighted message in channel
  # $0 = highlight color, $1 = nick mode, $2 = nick
  pubmsghinick = "{msgnick $1 $0$2-%n}";

  # channel name is printed with message
  msgchannel = "%Z{{ fg1_strip }}:%c$*%n";

  # private message, $0 = nick, $1 = host
  privmsg = "[%R$0%Z{{ fg1_strip }}(%r$1-%Z{{ fg1_strip }})%n] ";

  # private message from you, $0 = "msg", $1 = target nick
  ownprivmsg = "[%r$0%Z{{ fg1_strip }}(%R$1-%Z{{ fg1_strip }})%n] ";

  # own private message in query
  ownprivmsgnick = "{msgnick  $*}";
  ownprivnick = "%_$*%n";

  # private message in query
  privmsgnick = "{msgnick  %R$*%n}";

  ##
  ## Actions (/ME stuff)
  ##

  # used internally by this theme
  action_core = "%_ * $*%n";

  # generic one that's used by most actions
  action = "{action_core $*} ";

  # own action, both private/public
  ownaction = "{action $*}";

  # own action with target, both private/public
  ownaction_target = "{action_core $0}%Z{{ fg1_strip }}:%c$1%n ";

  # private action sent by others
  pvtaction = "%_ (*) $*%n ";
  pvtaction_query = "{action $*}";

  # public action sent by others
  pubaction = "{action $*}";


  ##
  ## other IRC events
  ##

  # whois
  whois = "%# $[8]0 : $1-";

  # notices
  ownnotice = "[%r$0%Z{{ fg1_strip }}(%R$1-%Z{{ fg1_strip }})]%n ";
  notice = "%Z{{ fg1_strip }}-%M$*%Z{{ fg1_strip }}-%n ";
  pubnotice = "%Z{{ fg1_strip }}-%M$0$1-%Z{{ fg1_strip }}-%n %|";
  pubnotice_channel = "%Z{{ fg1_strip }}:%m$*";
  pvtnotice_host = "%Z{{ fg1_strip }}(%m$*%Z{{ fg1_strip }})";
  servernotice = "%g!$*%n ";

  # CTCPs
  ownctcp = "[%r$0%Z{{ fg1_strip }}(%R$1-%Z{{ fg1_strip }})] ";
  ctcp = "%g$*%n";

  # wallops
  wallop = "%_$*%n: ";
  wallop_nick = "%n$*";
  wallop_action = "%_ * $*%n ";

  # netsplits
  netsplit = "%R$*%n";
  netjoin = "%C$*%n";

  # /names list
  names_prefix = "";
  names_nick = "[%_$0%_$1-] ";
  names_nick_op = "{names_nick $*}";
  names_nick_halfop = "{names_nick $*}";
  names_nick_voice = "{names_nick $*}";
  names_users = "[%g$*%n]";
  names_channel = "%G$*%n";

  # DCC
  dcc = "%g$*%n";
  dccfile = "%_$*%_";

  # DCC chat, own msg/action
  dccownmsg = "[%r$0%Z{{ fg1_strip }}($1-%Z{{ fg1_strip }})%n] ";
  dccownnick = "%R$*%n";
  dccownquerynick = "%_$*%n";
  dccownaction = "{action $*}";
  dccownaction_target = "{action_core $0}%Z{{ fg1_strip }}:%c$1%n ";

  # DCC chat, others
  dccmsg = "[%G$1-%Z{{ fg1_strip }}(%g$0%Z{{ fg1_strip }})%n] ";
  dccquerynick = "%G$*%n";
  dccaction = "%_ (*dcc*) $*%n %|";

  ##
  ## statusbar
  ##

  # default background for all statusbars. You can also give
  # the default foreground color for statusbar items.
  sb_background = "%z{{ bg2_strip }}%Z{{ fg0_strip }}";
  window_border = "%z{{ bg2_strip }}%Z{{ fg1_strip }}";

  # default backround for "default" statusbar group
  #sb_default_bg = "%4";
  # background for prompt / input line
  sb_prompt_bg = "%n";
  # background for info statusbar
  sb_info_bg = "%z{{ bg2_strip }}%Z{{ fg0_strip }}";
  # background for topicbar (same default)
  #sb_topic_bg = "%4";

  # text at the beginning of statusbars. "sb" already puts a space there,
  # so we don't use anything by default.
  #
  # Rounded ends: a Nerd Font half circle in the bar's colour on the
  # terminal's own background (%N) at each end. The end piece is aligned
  # right in irssi's default bar layout, so the bars stay full width.
  sbstart = "%N%Z{{ bg2_strip }}%z{{ bg2_strip }}%Z{{ fg0_strip }}";
  # text at the end of statusbars. Use space so that it's never
  # used for anything.
  sbend = "%N%Z{{ bg2_strip }}";

  # (no $* here: irssi drops a template whose arguments are empty, which
  # left the topic bar without its ends)
  topicsbstart = "{sbstart}";
  topicsbend = "{sbend}";

  prompt = "[$*] ";

  sb = " %Z{{ accent_strip }}[%n$*%Z{{ accent_strip }}]%n";
  sbmode = "(%Z{{ accent_strip }}+%n$*)";
  sbaway = " (%Z{{ warn_strip }}zZzZ%n)";
  sbservertag = ":$0 (change with ^X)";
  sbnickmode = "$0";

  # activity in statusbar

  # ',' separator
  sb_act_sep = "%Z{{ fg1_strip }}$*";
  # normal text
  sb_act_text = "%Z{{ fg1_strip }}$*";
  # public message
  sb_act_msg = "%Z{{ fg0_strip }}$*";
  # hilight
  sb_act_hilight = "%Z{{ accent_strip }}$*";
  # hilight with specified color, $0 = color, $1 = text
  sb_act_hilight_color = "$0$1-%n";
};
