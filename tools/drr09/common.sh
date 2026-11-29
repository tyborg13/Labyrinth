# Shared by the headless and native evidence launchers.
select_dragon() {
    dragon=$1
    case "$dragon" in
        tharokh) source_project="$PWD/../drr-02"; source_head=402df2482; depth=4
            actions="roar claw breath faultline stonewake hit death" ;;
        noctyrax) source_project="$PWD/../drr-04"; source_head=1c4214d16; depth=24
            actions="roar claw breath eclipse coil hit death" ;;
        *) printf 'Unknown proof dragon %s\n' "$dragon" >&2; return 1 ;;
    esac
    if [ "$(git -C "$source_project" rev-parse --short=9 HEAD)" != "$source_head" ] ||
            ! git -C "$source_project" diff --quiet HEAD --; then
        printf 'DRR09 requires unchanged source %s at %s\n' "$source_project" "$source_head" >&2
        return 1
    fi
    source_project=$(CDPATH= cd -- "$source_project" && pwd)
}

make_fixture() {
    mkdir -p "$1"
    python3 tools/inspection_fixture.py --task-id drr-09 --run-id "drr-09-${dragon}-$2" \
        --manifest "$1/fixture.json" --scenario dragon --dragon-id "$dragon" \
        --dragon-case encounter --dragon-depth "$depth" > "$1/fixture.log" 2>&1 ||
        { cat "$1/fixture.log" >&2; return 1; }
    python3 tools/drr01/finalize_fight.py --fixture-log "$1/fixture.log"
}
