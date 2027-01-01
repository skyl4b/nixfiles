let
  # Git filtering excludes scratch data; encode checkout paths for URI use.
  checkout = builtins.replaceStrings
    [ "%" " " "#" "?" ] [ "%25" "%20" "%23" "%3F" ]
    (toString ../..);
in
(builtins.getFlake "git+file://${checkout}").inputs
