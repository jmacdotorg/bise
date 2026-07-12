use Modern::Perl;
use Test::More;
use FindBin;
use JSON;

# Exercises the behavioral defenses and path_prefix support. See the fixture
# log at t/logs2/access.log and the config at t/conf/defenses.yaml.
#
# Under /blog, with swarm_min_ips: 3 and require_human on the "Any post" row:
#   * 10.0.0.1-3 share one User-Agent on /blog/p1.html -> a swarm, disregarded
#     (even though each carries a referer that would otherwise earn trust).
#   * 10.0.0.10 has a referer and visits across two days -> counted, and Regular.
#   * 10.0.0.11 views two distinct posts -> counted.
#   * 10.0.0.12 fetched a favicon -> counted.
#   * 10.0.0.13 is a lone, referer-less, single-page browser hit -> NOT counted.
#   * 10.0.0.14 is outside the /blog prefix -> ignored.
# So "Any post": 3 uniques, 1 regular.
#
# The "Feed" row omits require_human, so:
#   * 10.0.0.20 is a Feedbin aggregator reporting 4 subscribers -> +4.
#   * 10.0.0.21 is a NetNewsWire client -> +1.
# So "Feed": 5 uniques, 0 regulars.

my $config_file = "$FindBin::Bin/conf/defenses.yaml";
my $results_json =
    `$FindBin::Bin/../bin/bise -c $config_file -j $FindBin::Bin/logs2/access.log* 2>/dev/null`;
my $results = decode_json( $results_json );

my %by_label = map { $_->{label} => $_ } @{ $results->{reports} };

is( $by_label{'Any post'}{uniques},  3, 'require_human + swarm: 3 human posts readers' );
is( $by_label{'Any post'}{regulars}, 1, 'one of them is a Regular (2-day span)' );
is( $by_label{'Feed'}{uniques},      5, 'feed: 4 aggregator subscribers + 1 client' );
is( $by_label{'Feed'}{regulars},     0, 'no feed Regulars in fixture' );

done_testing();
