# THIS IS A STUB
{ den, ... }:
{
  den.aspects.games-extra = {
    includes = [
      den.aspects.games
    ];
    description = "Games packages, extra";
  };
  den.aspects.games = {
    description = "Games packages";
  };
}
