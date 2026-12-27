# aneks-theme.pl: irssi follows the desktop theme.
#
# apply-theme.sh writes ~/.irssi/aneks.theme (from templates/irssi.theme.tpl)
# on every theme switch and links this script into ~/.irssi/scripts/autorun.
# The script makes irssi use that theme with 24-bit colour, and reloads it
# whenever the file changes, so a running irssi changes colour along with
# everything else. No commands needed.
use strict;
use warnings;
use Irssi;

our $VERSION = '1.0';
our %IRSSI = (
    authors     => 'aneksz',
    name        => 'aneks-theme',
    description => 'Use ~/.irssi/aneks.theme and reload it when the desktop theme changes',
    license     => 'MIT',
);

my $file = Irssi::get_irssi_dir() . '/aneks.theme';
my $seen = 0;    # the theme file's last modified time we acted on

sub check {
    my @st = stat($file);
    return unless @st;
    my $mtime = $st[9];
    return if $mtime == $seen;
    my $first = ($seen == 0);
    $seen = $mtime;

    # the theme uses exact colours (%Z / %z), which need this on
    Irssi::command('^set colors_ansi_24bit on')
        unless Irssi::settings_get_bool('colors_ansi_24bit');

    if (Irssi::settings_get_str('theme') ne 'aneks') {
        Irssi::command('^set theme aneks');
    } elsif (!$first) {
        # irssi re-reads a theme file when it's chosen again and has changed;
        # stepping through the default makes it choose it again
        Irssi::command('^set theme default');
        Irssi::command('^set theme aneks');
    }
}

check();
Irssi::timeout_add(2000, \&check, undef);
