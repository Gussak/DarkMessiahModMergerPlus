# SPDX-License-Identifier: Apache-2.0

#git archive --format=zip -o GSK_ModMerger_AndMiniMods_Release.zip HEAD

# to comply with nexusmod restriction
git archive --format=zip -o GSK_ModMerger_AndMiniMods_Release.zip HEAD -- . ":(exclude)launchappminimized"

ls -l GSK_ModMerger_AndMiniMods_Release.zip
