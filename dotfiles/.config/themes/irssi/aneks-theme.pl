# aneks-theme.pl: irssi follows the desktop theme.
#
# apply-theme.sh writes ~/.irssi/aneks.theme (from templates/irssi.theme.tpl)
# on every theme switch and links this script into ~/.irssi/scripts/autorun.
# The script makes irssi use that theme, and reloads it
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

    # (The theme's exact colours (%Z / %z) show as they are with 24-bit colour,
    # or as the nearest of 256 colours in an irssi built without it, as
    # NixOS's is; either way they read fine, so nothing to switch on here.)

    if (Irssi::settings_get_str('theme') ne 'aneks') {
        Irssi::command('^set theme aneks');
    } elsif (!$first) {
        # irssi re-reads a theme file when it's chosen again and has changed;
        # stepping through the default makes it choose it again
        Irssi::command('^set theme default');
        Irssi::command('^set theme aneks');
    }
    # bars that rarely change (the topic bar) only repaint when something
    # happens in them, so repaint the whole screen with the new colours
    Irssi::command('^redraw') unless $first;
}

check();
Irssi::timeout_add(2000, \&check, undef);
