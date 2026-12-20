$Root = (Resolve-Path "$PSScriptRoot\..").Path
docker run --rm -v "${Root}:/src" -w /src duocore-builder make $args
