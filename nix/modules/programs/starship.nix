_: {
  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    enableBashIntegration = true;
    settings = {
      # Default `$all` with the VCS modules replaced by `$vcs`; `$all` would
      # otherwise repeat the git modules next to `$vcs`.
      format = builtins.concatStringsSep "" [
        "$username$hostname$localip$shlvl$singularity$kubernetes$nats"
        "$directory$vcsh$vcs"
        "$docker_context$package$bun$c$cmake$cobol$cpp$daml$dart$deno$dotnet$elixir$elm$erlang$fennel$fortran$gleam$golang$gradle$haskell$haxe$helm$java$julia$kotlin$lua$maven$mojo$nim$nodejs$ocaml$odin$opa$perl$php$pulumi$purescript$python$quarto$raku$rlang$red$ruby$rust$scala$solidity$swift$terraform$typst$vlang$vagrant$xmake$zig$buf"
        "$guix_shell$nix_shell$conda$pixi$meson$spack$memory_usage$aws$gcloud$openstack$azure$direnv$env_var$mise$crystal$sudo$cmd_duration"
        "$line_break$jobs$battery$time$status$container$netns$os$shell$character"
      ];

      cmd_duration.disabled = true;
      jobs.disabled = true;

      vcs = {
        order = ["jj" "git" "hg" "pijul" "fossil"];
        jj_modules = "$jj_bookmark$jj_change\${custom.jj_description}$jj_metrics$jj_status";
      };

      # Match `jj log`: 8-char change and commit IDs.
      jj_change = {
        format = "$change $commit ";
        change_hash_length = 8;
        commit_hash_length = 8;
      };

      jj_status = {
        hidden = "⊘";
        added = "+$count";
        deleted = "✘$count";
        modified = "~$count";
        renamed = "»$count";
      };

      # None of the built-in jj modules show the description. It only renders
      # inside vcs.jj_modules, so it never runs outside jj repos.
      custom.jj_description = {
        when = true;
        shell = ["sh"];
        command = ''
          jj --ignore-working-copy --no-integrate-operation --quiet --color never log --no-graph -r @ -T '
            if(description,
              "\"" ++ if(description.first_line().substr(0, 24).starts_with(description.first_line()),
                description.first_line(),
                description.first_line().substr(0, 23) ++ "…") ++ "\"")'
        '';
        format = "([$output]($style) )";
        style = "italic";
      };
    };
  };
}
