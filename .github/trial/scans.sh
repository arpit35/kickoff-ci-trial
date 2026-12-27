# A new project with every module passes its own security job.
. .github/trial/lib.sh
skill
node "$TEMP/skill/.github/scripts/sample-project.mjs" "$TEMP/all" | tail -3
expect 0 "a new project passes its own scans" - bash "$TEMP/skill/.github/scripts/scan-project.sh" "$TEMP/all"
end
