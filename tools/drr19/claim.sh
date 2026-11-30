# The fixed child is an atomic claim even when concurrent invocations both see an empty directory.
claim_output() {
    mkdir -p "$1"
    if ! contents=$(ls -Aq "$1"); then
        printf '%s\n' "DRR19 could not list proof directory: $1" >&2
        return 1
    fi
    if [ -n "$contents" ]; then
        printf '%s\n' "DRR19 proof directory is nonempty: $1" >&2
        return 1
    fi
    mkdir "$1/contracts"
}
