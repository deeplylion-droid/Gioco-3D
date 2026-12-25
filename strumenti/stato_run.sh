#!/bin/bash
# stato di un run e dei suoi lavori
R=repos/deeplylion-droid/Gioco-3D
gh api "$R/actions/runs/$1" -q '"\(.id) \(.name) \(.status) \(.conclusion) \(.head_branch) \(.created_at)"'
gh api "$R/actions/runs/$1/jobs?per_page=100" -q '.jobs[] | "\(.id) \(.status) \(.conclusion) \(.started_at) \(.completed_at) \(.name)"'
