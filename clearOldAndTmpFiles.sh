#!/bin/bash

# SPDX-License-Identifier: Apache-2.0

while [[ ! -f "./allMergerScriptsGenericConfig.sh" ]];do cd ..;done; source "./allMergerScriptsGenericConfig.sh"; FUNCminiModInit "$@"

(
	cd "${strPathMainModFolder}/_mods/MultiplyEnemies/content/cfg"
	FUNCtrash \
		"gskmap_"*".cfg.condump_CLEAN.txt."*".bkp" \
		"gskmap_"*".cfg.condump_CLEAN.txt.TMP.txt" \
		"gskmap_"*".cfg.condump_CLEAN.txt.NEW.txt" \
		"gskmap_"*".cfg.condump.txt" \
		"gskmap_"*".cfg.condump.txt."*".bkp" \
		"gskmap_"*".cfg."*".bkp"
)

(
	if [[ -d "${strGameInstallMainFolder}/${strGameSubRelatFolderWriteAllHere}" ]];then
		cd "${strGameInstallMainFolder}/${strGameSubRelatFolderWriteAllHere}"
	else
		cd "${strGameInstallMainFolder}.0.WriteLayer/${strGameSubRelatFolderWriteAllHere}"
	fi

	FUNCtrash \
		"demoheader.tmp.SnapShot_ID_"*".bkp" \
		"demoheader.tmp.SnapShot_ID_"*".bkp.Strings.txt" \
		"condump"*".txt" &&:

	#set -x
	#ls -1t "SAVE/mm-"*".sav" |while read strFl;do
		#: ${iCount:=0}
		#((iCount++))&&:
		#declare -p iCount
	#done
	mapfile -t aFl < <(ls -1t "SAVE/mm-"*".sav")
	nSz="${#aFl[@]}"
	if((nSz>10));then
		for((i=10;i<nSz;i++));do
			FUNCtrash "${aFl[$i]}"
		done
	fi
)

