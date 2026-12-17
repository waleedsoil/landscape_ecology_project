use strict;
use warnings;
use JSON::PP qw(encode_json decode_json);
use IPC::Open2;
use POSIX qw(strftime);

my ($mode, $revision, $brain, $base) = @ARGV;
die "Invalid check-in\n" unless $revision =~ /^[0-9a-f]{40}$/ &&
    $brain =~ /^(MATCH|DIFFERENT)$/ && $base =~ /^(INCLUDES|BEHIND|UNKNOWN)$/;
my @team = qw(amatulifa waleedsoil PMK96SL Abakar946);
my $repo = 'waleedsoil/landscape_ecology_project';
my $issue = "/repos/$repo/issues/2/comments";
my $marker = '<!-- group4-brain-v1 -->';
my $token;
sub capture {
    open my $fh, '-|', @_ or return '';
    local $/;
    my $value = <$fh> // '';
    close $fh or return '';
    $value =~ s/\s+$//;
    return $value;
}
sub request {
    my ($method, $path, $body) = @_;
    my @cmd = ('curl','-q','-fsS','--connect-timeout','6','--max-time','20',
               '-X',$method,'-H','Content-Type: application/json','-H','@-');
    push @cmd, '--data-binary', encode_json({body=>$body}) if defined $body;
    my $pid = open2(my $out,my $in,@cmd,"https://api.github.com$path");
    print $in "Authorization: Bearer $token\n" if defined $token;
    close $in;
    local $/;
    my $json = <$out>;
    close $out;
    waitpid $pid,0;
    die "GitHub $method failed. Check issue #2 and account permissions.\n" if $?;
    return decode_json($json);
}
sub identity {
    local $ENV{GIT_TERMINAL_PROMPT} = '0';
    local $ENV{GCM_INTERACTIVE} = 'never';
    if (grep { -x "$_/gh" || -x "$_/gh.exe" } split /:/, $ENV{PATH}) {
        $token = capture('gh','auth','token','--hostname','github.com');
    }
    unless ($token) {
        my $pid = open2(my $out,my $in,'git','credential','fill');
        print $in "protocol=https\nhost=github.com\npath=$repo.git\n\n";
        close $in;
        while (<$out>) { $token=$1 if /^password=([a-zA-Z0-9_]+)\s*$/ }
        close $out;
        waitpid $pid,0;
    }
    die "Sign in with Git HTTPS or gh first.\n" unless $token && $token =~ /^[a-zA-Z0-9_]+$/;
    my $login = request('GET','/user')->{login};
    die "Account outside team. Nothing published.\n" unless grep { $_ eq $login } @team;
    return $login;
}
my $setting = capture('git','config','--local','--get','brain.share');
my $login;
if ($mode eq '--enable' || ($mode eq '--auto' && $setting && $setting ne 'off')) {
    $login = identity();
    die "Signed-in account changed. Verify and re-enable sharing.\n"
        if $mode ne '--enable' && $setting ne $login;
}
my %latest;
my $refresh = time;
for (my $page=1;;$page++) {
    # Avoid a stale public response immediately after a member checks in.
    my $list = request('GET',"$issue?per_page=100&page=$page&refresh=$refresh");
    for my $c (@$list) {
        my $name = $c->{user}{login};
        next unless grep { $_ eq $name } @team;
        next unless $c->{body} =~ /^\Q$marker\E\r?\n/;
        $latest{$name}=$c if !$latest{$name} || $c->{updated_at} gt $latest{$name}{updated_at};
    }
    last if @$list < 100;
}
if ($login) {
    my $now = strftime('%Y-%m-%dT%H:%M:%SZ',gmtime);
    my $body = "$marker\nBrain: **$brain** | HEAD: **$base** | Main: $revision | Checked: $now";
    my $old = $latest{$login};
    my $new = $old ? request('PATCH',"/repos/$repo/issues/comments/".$old->{id},$body)
                   : request('POST',$issue,$body);
    die "Could not verify check-in.\n" unless $new->{body} eq $body && $new->{user}{login} eq $login;
    $latest{$login}=$new;
    system('git','config','--local','brain.share',$login)==0 or die "Cannot save preference\n"
        if $mode eq '--enable';
    print "Updated public check-in for $login on issue #2.\n";
} elsif ($mode eq '--auto') {
    print "Sharing off. Run git brain --enable once to publish account, UTC time, main SHA, HEAD ancestry and brain match on public issue #2.\n";
}
print "Last reports on https://github.com/$repo/issues/2 (UTC, not live)\n";
printf "%-13s %-21s %-10s %-11s %s\n",qw(Account Received Brain HEAD Main);
for my $name (@team) {
    my $c=$latest{$name};
    if (!$c) { printf "%-13s No check-in\n",$name; next }
    if ($c->{body} =~ /\nBrain: \*\*(MATCH|DIFFERENT)\*\* \| HEAD: \*\*(INCLUDES|BEHIND|UNKNOWN)\*\* \| Main: ([a-f0-9]{40}) \| Checked: [0-9TZ:-]+$/) {
        my ($files,$state,$sha)=($1,$2,$3);
        printf "%-13s %-21s %-10s %-11s %s %s\n",$name,$c->{updated_at},$files,$state,
            substr($sha,0,8),($sha eq $revision ? 'same revision' : 'OLD REVISION');
    } else { print "$name  Unrecognized report\n" }
}
