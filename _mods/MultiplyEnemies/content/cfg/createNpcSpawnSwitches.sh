#!/bin/bash

# SPDX-License-Identifier: Apache-2.0

lstrUseThisSector=""
while [[ ! -f "./allMergerScriptsGenericConfig.sh" ]];do cd ..;done; source "./allMergerScriptsGenericConfig.sh"; FUNCminiModInit "$@"

: ${strSpawnerMode:=Summoning} #help "MoreFoes" or "Summoning"

bWarnMissingSupport=false
bWarnPlayerInputsNmNotSet=false

strFlDBsummoningsCache="summonings.cache.sh.tmp"
strFlDBsummoningsCacheKey="${strFlDBsummoningsCache}.key.txt"
strCacheKeyNew="$(cd "$strGameInstallMainFolder";ls -lR |egrep ".*[.]cfg$" |egrep -v "gskTeleMarkers[.]cfg|[.]sh[.]cfg|[.]SUCCESS[.]cfg" 2>/dev/null)" #could be just the blood summoner cfg file tho, just in case someone adds new stuff in other cfg files
if [[ -f "$strFlDBsummoningsCacheKey" ]];then
	if ! cmp "$strFlDBsummoningsCacheKey" <(echo "${strCacheKeyNew}");then
		FUNCtrash "$strFlDBsummoningsCache"
		echo "$strCacheKeyNew" >"${strFlDBsummoningsCacheKey}"
	fi
fi

iTotEntryDataLines=7

: ${strFlDBsummoningsTmp:="${strFlDBsummoningsCache}"} #help internal use
export strFlDBsummoningsTmp
bOldSummonCacheLoaded=false
if [[ -f "$strFlDBsummoningsTmp" ]];then
	source "$strFlDBsummoningsTmp"
	bOldSummonCacheLoaded=true
else
	astrNPCsummonTmp_ID=()
	astrNPCsummonTmp_Cost=()
	astrNPCsummon_ID=()
	astrNPCsummon_Cost=()
	astrNPCsummon_Type=()
	#declare -A astrNPCsummonings_Cost
	#declare -A astrNPCsummonings_CostTmp
	mapfile -t astrNPCsummoningsLines < <(cd "$strGameInstallMainFolder"; egrep "^alias [+]*gskSummon" * -iRIah --include="*.cfg" |egrep -v "gskSummon[a-zA-Z0-9_]*(Spawn|Switch|Food)" |sort -u) #gskSummonFood is a dup generic easy food spwning alias
	#if [[ "$strSpawnerMode" == Summoning ]];then
	if true;then
		for strLnData in "${astrNPCsummoningsLines[@]}";do
			strAliasSummon="$(echo "$strLnData" |awk '{print $2}')"
			#declare -p strAliasSummon
			FUNCcostHP "${strAliasSummon}" >/dev/null
			astrNPCsummonTmp_ID+=("${strAliasSummon}")
			astrNPCsummonTmp_Cost+=("${FUNCcostHP_nCost}")
			#astrNPCsummonings_CostTmp["$strAliasSummon"]="${FUNCcostHP_nCost}"
		done
		
		# sort by type
		FUNCfillByType_astrAlreadyUsed=()
		function FUNCfillByType() {
			#local lstrOptNot="";if [[ "$1" == --not ]];then lstrOptNot="-v";shift;fi
			local lbOptNot=false;if [[ "$1" == --not ]];then lstrOptNot=true;shift;fi
			local lstrTypeID="$1";shift
			local lstrTypeRegex="$1";shift
			
			#declare -g FUNCfillByType_regexAlreadyUsed=""
			#if [[ -n "${FUNCfillByType_regexAlreadyUsed}" ]];then
				#FUNCfillByType_regexAlreadyUsed+="|"
			#fi
			#FUNCfillByType_regexAlreadyUsed+="$lstrTypeRegex"
			
			#for strAlias in "${!astrNPCsummonings_CostTmp[@]}";do
			local i
			for((i=0;i<${#astrNPCsummonTmp_ID[@]};i++));do
				#if echo "$strAlias" |egrep -i "$lstrTypeRegex";then
					#astrNPCsummonings_Cost[${strAlias}]="${astrNPCsummonings_CostTmp[${strAlias}]}"
					#unset astrNPCsummonings_CostTmp[${strAlias}]
				#fi
				#if echo "${astrNPCsummonTmp_ID[$i]}" |egrep $lstrOptNot -i "$lstrTypeRegex";then
				if echo "${astrNPCsummonTmp_ID[$i]}" |egrep -iq "$lstrTypeRegex";then
					local lbAdd=true
					#if $lbOptNot;then
						local lstrChkNot
						for lstrChkNot in "${FUNCfillByType_astrAlreadyUsed[@]}";do
							if [[ "${astrNPCsummonTmp_ID[$i]}" == "$lstrChkNot" ]];then
								lbAdd=false
								break
							fi
						done
					#fi
					if $lbAdd;then
						astrNPCsummon_ID+=("${astrNPCsummonTmp_ID[$i]}")
						astrNPCsummon_Cost+=("${astrNPCsummonTmp_Cost[$i]}")
						astrNPCsummon_Type+=("${lstrTypeID}")
						FUNCfillByType_astrAlreadyUsed+=("${astrNPCsummonTmp_ID[$i]}")
					fi
				fi
			done
		}
		# aliases size limit is 30. So better add these hints there: npc food etc...
		FUNCfillByType "MapDevDummy"   "^gskSummonDev" #KEEP ON TOP as may clash with others below. dummy location markers to spawn special things only thru mapadds feature
		FUNCfillByType "Simulated"     "^gskSummonSim" #KEEP ON TOP as may clash with others below. items otherwise impossible to be spawned
		FUNCfillByType "FriendlyNPCs"  "^([+]gskSummonGuard|[+]gskSummonWizard|[+]gskSummonGuardBow|[+]gskSummonGuardShield|[+]gskSummonGuardMini)$|villager" #friendly NPCs
		FUNCfillByType "EtcNPCs"       "corpse" #etc NPCs
		FUNCfillByType "FoeNPCs"       "necroguard|necromancer|spider|facehugger|undead|goblin|lich|orc|specter" #foe NPCs
		FUNCfillByType "POTIONS"       "potion"
		FUNCfillByType "Scrolls"       "scroll"
		FUNCfillByType "DummyNPCs"     "crow|seagull|dog|pig" #harmless NPCs
		FUNCfillByType "FOOD"          "leek|bread|rib|fish|chicken|banana|food|fibs|garlic|ham|mushroom|pie" #food
		FUNCfillByType "Weapons/Tools" "Tool|Weapon" #tools/weapons
		#FUNCfillByType --not "${FUNCfillByType_regexAlreadyUsed}" #everything else
		FUNCfillByType --not "ETC" ".*" #everything else
	fi
	#mapfile -t astrNPCsummonings_Cost < <(for strLnData in "${astrNPCsummoningsLines[@]}";do echo "$strLnData";done |awk '{print $2}' |sort -u)
	#declare -p astrNPCsummonings_Cost |sed -r -e "$strSedArrayIDsToLn"
	astrDBlist=(astrNPCsummoningsLines astrNPCsummonTmp_ID astrNPCsummon_Cost FUNCfillByType_astrAlreadyUsed astrNPCsummon_ID astrNPCsummon_Type)
	declare -p "${astrDBlist[@]}" |sed -r -e "$strSedArrayIDsToLn"
	
	#export strFlDBsummoningsTmp="$(mktemp)"
	declare -p "${astrDBlist[@]}" >"$strFlDBsummoningsTmp"
fi

# beware: necroguards, necromancers and undead are the only ones of the same faction right? so only these can be placed together without beggining a fight. TODO: there is a factions config file
astrNPCmoreFoes=( # shall be game commands or my configured alisases (that will look like a game command)
	#mm_npc_create_aratrok
	#mm_npc_create_cyclope
	#mm_npc_create_death_knight
	mm_npc_create_death_knight_shield
	mm_npc_create_ghoul
	mm_npc_create_goblin
	#mm_npc_create_human_guard #this is friendly right?
	#mm_npc_create_human_guard_bow #this is friendly right?
	#mm_npc_create_human_guard_shield #this is friendly right?
	mm_npc_create_lich
	mm_npc_create_lich_king
	#mm_npc_create_necro_guard
	mm_npc_create_necro_guard_bow # good because they wont drop arrows and wont make it easier
	mm_npc_create_necro_guard_shield # this would drop the shield I guess, use just one per room and only if you have no shield (tho they seem to fight better? but still very weak against lethal things like fire, drowning etc)
	mm_npc_create_necromancer
	mm_npc_create_necromancer_lord
	#mm_npc_create_orc_sword
	mm_npc_create_orc_sword_bow
	mm_npc_create_orc_sword_shield
	mm_npc_create_servant_specter
	mm_npc_create_spider
	#mm_npc_create_spider_mini #do not use this one, it will encumber AI and RAM too that is better for challenging NPCs.
	mm_npc_create_undead
	#mm_npc_create_villager_undead
	#mm_npc_create_wizard #this is friendly right?
	mm_npc_create_facehugger # custom alias created now
)

function FUNCfixPosAng() {
	./analyzeGetSetPosAngleDiscrepancy.sh -f "$1"
}

function FUNCposAngEchoOrCmdPipe() { # it is impossible (?) to let console echo cmd print ';', so the only way it so use like ':' instead
	local lstr="${1-}"
	
	if [[ -z "$lstr" ]];then read lstr;fi
	
	if [[ "$lstr" =~ .*\;.* ]];then
		echo "$lstr" |tr ';' ':'
	else
		echo "$lstr" |tr ':' ';'
	fi
}
FUNCposAngAsCmd()       { echo "$1" |tr ':' ';' |sed -r -e 's@^\s*|\s*$@@g'; }
FUNCposAngAsEcho()      { echo "$1" |tr ';' ':' |sed -r -e 's@^\s*|\s*$@@g'; }
FUNCposAngAsEchoShort() { echo "$1" |tr ';' ':' |sed -r -e 's@^\s*|\s*$@@g' -e 's@[.][0-9]*@@g'; } # removes float precision

function FUNCaliasNpcSpawner() {
	local liCurrentIndex="$1";shift
	local lstrType="$1";shift
	local lstrShortName="$1";shift
	local liTot="$1";shift
	
	local liMaxIndex="$((liTot-1))"
	local lstrInfo="( $i / $liMaxIndex )"
	# alias name limit is 30 chars

	local lstrBeginLoopHint="";if((liCurrentIndex==0));then lstrBeginLoopHint=" <> <> <> <> <> <> <> <> <> <>";fi
	local iPrevious=$((liCurrentIndex-1));if((iPrevious==-1));then iPrevious=$liMaxIndex;fi
	echo ""
	echo "alias +gsk${lstrType}Switch_${liCurrentIndex} \"\
gskEchoOn; \
contimes 50; \
echo CFG_CREATE${lstrInfo}:${lstrShortName}${lstrBeginLoopHint}; \
alias +gsk${lstrType}Spawn      +gsk${lstrType}Spawn_${liCurrentIndex}; \
alias -gsk${lstrType}Spawn      -gsk${lstrType}Spawn_${liCurrentIndex}; \
alias +gsk${lstrType}SwitchPrev +gsk${lstrType}Switch_${iPrevious}; \
alias +gsk${lstrType}Switch     +gsk${lstrType}Switch_${iNext}; \
alias +gsk${lstrType}SwitchNext +gsk${lstrType}Switch_${iNext}; \
+pauseSummonCycle; \
\"" #why there is Switch and SwitchNext? because SwitchNext is easy to understand. Switch was old one but it is already configured as a keybinding. TODO update the keybinding to SwitchNext
	echo "alias -gsk${lstrType}Switch_${liCurrentIndex} \"gskEchoOff; -pauseSummonCycle;\""
	echo "alias +gsk${lstrType}Spawn_${liCurrentIndex} \"\
gskSpawnHintData; \
echo ${strSpawnCommand}; echo ${strSpawnCommand}; \
${strSpawnCommand}; \
\"" #this way, it creates a reusable log to quickly place all NPCs again!!! OBS.: getpos 2 times is because the engine bugs and may not print one character some times
	strSpawnCommandLift=""
	if [[ "${strSpawnCommand:0:1}" == "+" ]];then strSpawnCommandLift="-${strSpawnCommand:1}";fi
	echo "alias -gsk${lstrType}Spawn_${liCurrentIndex} \"\
ent_setname gskSpawnNameOk; ${strSpawnCommandLift}; \
\"" #it is important to wait the spawn happen before assigning a name to it
}

: ${strExecEdit:=geany} #help
: ${bAutoFixMissingChars:=true} #help the engine may not print all charaters in a line, so usually repeating the command will provide a 2nd line with the missing char

strSpawnHintCore="gskSpawnHint_gskSpawnHint_gskSpawnHint"
function FUNCchkSpawnHintData() {
	local lstrSpawnHintDataKeyRef="echo ${strSpawnHintCore}; gskTargetPos;gskTargetPos; getpos;getpos; " #this was the last sync alias value
	local lstrSpawnHintDataKeyCheck="$(egrep "^alias\s*gskSpawnHintData\s+" "${strPathMainModFolder}/_mods/000gskBaseLib/content/cfg/gskBaseLib.cfg" |sed -r -e 's@.*\"(echo gskSpawnHint.*)\".*@\1@g')"
	if [[ "$lstrSpawnHintDataKeyRef" != "$lstrSpawnHintDataKeyCheck" ]];then
		declare -p lstrSpawnHintDataKeyRef lstrSpawnHintDataKeyCheck
		FUNCexit 1 "gskSpawnHintData is not in sync. update lstrSpawnHintDataKeyRef and the code support here."
	fi
}


function FUNCvalidateNPC() {
	local lstrChkNpc="$1";shift
	local lstrFlCondump="$1";shift
	local lLn="$1";shift
	
	local lbFound=false
	local i
	for((i=0;i<${#astrNPCmoreFoes[@]};i++));do
		local lstrNPC="${astrNPCmoreFoes[$i]}"
		#declare -p lstrNPC lstrChkNpc
		if [[ "$lstrChkNpc" == "$lstrNPC" ]];then lbFound=true;break;fi
	done
	for((i=0;i<${#astrNPCsummon_ID[@]};i++));do
		local lstrNPC="${astrNPCsummon_ID[$i]}"
		if [[ "$lstrChkNpc" == "$lstrNPC" ]];then lbFound=true;break;fi
	done
	if ! $lbFound;then
		FUNCechoInfo "[ERROR:invalidNPC] '$lstrChkNpc' ( the engine sometimes do not print some letters!!! :O )"
		"$strExecEdit" "$lstrFlCondump:$((lLn+1))"  #editors begin in line 1 not 0
		FUNCexit 1
	fi
}

function FUNCechoAndFillFile() {
	FUNCchkCfgScriptLineSz "$1"
#	echo "$1" |tee -a "$strMapCfgFile"
	echo "$1" >>"$strMapCfgFile"
}

bCreateSpawnsForCurrentMap=false
: ${bCreateSummonList:=false} #help
#bUpdateCondumpBkp=false
astrAllParams=("$@")
lstrUseThisMap=""
bRedoAll=false
lstrExtractSectorName=""
while [[ $# -gt 0 && "${1:0:1}" == "-" ]];do
	#if [[ "${1}" == "-d" ]];then #help update condump backup file using latest condump
		#bUpdateCondumpBkp=true
	if [[ "${1}" == "-c" ]];then #help read last condump and prepare a cfg file to help fill a map with placed NPCs
		bCreateSpawnsForCurrentMap=true
	elif [[ "${1}" == "-m" ]];then #help <lstrUseThisMap> <lstrUseThisSector> specify a map like 'l02_b1' and a sector like '02_FrontYard_OK', now it will look for a cleaned condump file for it. lstrUseThisSector can be empty like "" if there is no sector because the map is too small.
		shift;lstrUseThisMap="${1}"
		shift;lstrUseThisSector="${1}"
		bCreateSpawnsForCurrentMap=true
	elif [[ "${1}" == "-M" ]];then #help like -m but a single string like l02_b2-05_Library_OK will become lstrUseThisMap=l02_b2 and lstrUseThisSector=05_Library_OK. You can use just the filename also like gskmap_l02_b2-05_Library_OK.cfg
		shift;lstrMapAndSector="${1}"
		lstrMapAndSector="${lstrMapAndSector#gskmap_}"
		lstrMapAndSector="${lstrMapAndSector%.condump.txt}" #to make it easier to use direcly from the first file we create
		lstrMapAndSector="${lstrMapAndSector%.condump_CLEAN.txt}" #too
		lstrMapAndSector="${lstrMapAndSector%.cfg}"
		lstrUseThisMap="$(     echo "$lstrMapAndSector" |sed -r -e 's@(.*)-(.*)@\1@g')"
		if [[ "$lstrMapAndSector" =~ .*[-].* ]];then
			lstrUseThisSector="$(echo "$lstrMapAndSector" |sed -r -e 's@(.*)-(.*)@\2@g')"
		else
			lstrUseThisSector=""
		fi
		bCreateSpawnsForCurrentMap=true
	elif [[ "${1}" == "-s" ]];then #help <lstrUseThisSector> same as -c but you can prepare a smaller SECTOR area in that map with loads of foes to not encumber the engine, ex.: "02_FrontYard_OK" for gskmap_l02_b1-02_FrontYard_OK.cfg
		shift;lstrUseThisSector="${1}"
		bCreateSpawnsForCurrentMap=true
	elif [[ "${1}" == "--extractSector" ]];then #help <lstrExtractSectorFromXYZ> <lstrExtractSectorToXYZ> <lstrExtractSectorName> XYZ is comma separated 3D positions you can get thru console 'getpos' to determine a box where all spawn requests will be detected. Ex.: ./createNpcSpawnSwitches.sh --extractSector "585.749634 -3053.898193 74.14216" "1113.732056 -2122.754639 940.90033" "35_TMP" -M gskmap_L00-30_FirstLever.cfg  #!!!IMPORTANT!!!make it sure to copy from the original file all gskSpawn options and other stuff on the top that may be missing, into the remaining data file.
		shift;lstrExtractSectorFromXYZ="${1}"
		shift;lstrExtractSectorToXYZ="${1}"
		shift;lstrExtractSectorName="${1}"
		bCreateSpawnsForCurrentMap=true
		# Goal is to go thru all spawn requests and filter in (generate output) only the ones inside that 3D box, while creating a new file for the new sector, and a new file for the remaining
	elif [[ "${1}" == "--redoall" ]];then #help mainly to be used after patching this script
		bRedoAll=true
	elif [[ "${1}" == "--summon" ]];then #help create summoning alises list for many NPCs and items
		bCreateSummonList=true
	elif [[ "${1}" == "--invert" ]];then #help <strFl> invert spawn order of ex.: gskmap_L00-10_BeginningEntrance.cfg.condump_CLEAN.txt
		set -x
		strFl="$1"; mapfile -t astrEntryList < <(cat "$strFl" |egrep gskSpawnHint -A $((iTotEntryDataLines-1)) |tr '\n' '@' |sed -r 's/@gskSpawnHint/\n@gskSpawnHint/g'); for((i=${#astrEntryList[@]}-1;i>0;i--));do echo "${astrEntryList[$i]}";done |tr '@' '\n' >"${strFl}.inverted_TMP.txt"
		set +x
		exit 0
	elif [[ "${1}" == "--clean" ]];then #help clean temp files
		mapfile -t astrFlCleanList < <(ls -1 *.NEW.txt *.TMP.txt *.cfg.condump.txt *.bkp)
		FUNCtrash "${astrFlCleanList[@]}"
		exit 0
	else
		FUNCechoInfo "[ERROR] invalid option: $@"
		exit 1
	fi
	shift
done

nSectorIndex=0
if [[ -n "$lstrUseThisSector" ]];then
	nSectorIndex="$(echo "$lstrUseThisSector" |sed -r -e 's@^([0-9]*)_.*@\1@g')"
	nSectorIndex=$((10#${nSectorIndex}))&&:
fi

if [[ -n "$lstrUseThisSector" ]] && [[ "$lstrUseThisSector" =~ .*[.].* ]];then
	FUNCexit 1 "invalid sector, put no dots on it: '$lstrUseThisSector'"
fi

: ${nCPUCores:="$(grep "core id" /proc/cpuinfo |wc -l)"} #help
: ${nRedoAllMultiThread:=$((nCPUCores-1))} #help set to 1 to disable multithread. tot -1 to try avoid sys hang/freeze but... 16 threads in 8 cores would still require to be (nCPUCores/2)-1 to keep a full core unused by this...
if((nRedoAllMultiThread>nCPUCores));then nRedoAllMultiThread=$nCPUCores;fi
declare -p nCPUCores nRedoAllMultiThread

if $bRedoAll;then
	# bigger files will be processed first as they stay longer processing so more CPU cores will be used simultaneously
	mapfile -t astrRedoAll < <(ls -1S gskmap_*.cfg.condump_CLEAN.txt |egrep -vi "SKIP") # |sed -r -e 's@gskmap_(.*)[.]cfg@\1@g')
	declare -p astrRedoAll |tr '[' '\n'
	
	: ${bRedoDryRun:=false} #help
	: ${bRedoForce:=false} #help
	
	strMTBN="GSK_MoreFoes_MT_"
	FUNCwaitMtEnd() {
		local lTot="${1}";shift
		local liWaitAmount="${1}";shift
		local liLastIndex="${1}";shift
		while true;do
			nCurrentMT=$(pgrep -fa "xterm -title ${strMTBN}" |wc -l)&&:
			if(( nCurrentMT < liWaitAmount ));then break;fi
			echo -ne "Wait JobCount($liLastIndex/$lTot) MT($nCurrentMT/${liWaitAmount})\r"
			read -n 1 -t 1&&:;
		done
	}
	iMTindex=1
	
	# it is important to clean the autogenerated in case the data source filename is modified to avoid dups mess
	if $bRedoForce;then
		set -x ; find "../mapadds/" -iname "gskmap_L*.cfg.AUTOGEN_MapAdds.txt" -exec trash '{}' \; ; set +x
	fi
	
	for strFlRedo in "${astrRedoAll[@]}";do
		echo
		echo "=============== $strFlRedo ==============="
		echo "=============== $strFlRedo ==============="
		echo "=============== $strFlRedo ==============="
		
		strFlCfg="${strFlRedo%.condump_CLEAN.txt}"
		#strMapRegex="gskmap_(.*)([-])?(.*)[.]cfg"
		#strMapNm="$(    echo "$strFlCfg" |sed -r -e "s@${strMapRegex}@\1@g")"
		strMapNm="$(echo "$strFlCfg" |sed -r -e "s@gskmap_([^-.]*).*@\1@g")"
		strMapSector="";if [[ "$strFlCfg" =~ .*-.* ]];then strMapSector="$(echo "$strFlCfg" |sed -r -e "s@gskmap_(.*)[-](.*)[.]cfg@\2@g")";fi
		strFlMapAdds="../mapadds/${strMapNm}/${strFlCfg}.AUTOGEN_MapAdds.txt"
		ls -l --time-style=full-iso "$strFlCfg" "$strFlMapAdds" "$strFlRedo"&&:
		
		nSpawnCount="$(egrep -c "gskSpawnHint" "$strFlRedo")" #this will match at least one of the 3 in a single line
		#nSpawnMapAdds="$(egrep '"targetname".*"gskSpawn.*' "$strFlMapAdds" |egrep -v "TODO" -c)"&&:
		if ! egrep -q "prop at .* missing modelname" "$strFlRedo";then
			echo "WARNING: skipping, is not mapadds ready..."
			read -n 1 -t 1&&:
			continue;
		fi
		nSpawnMapAdds="$(egrep 'gskSpawn[^",]*' "$strFlMapAdds" -o |egrep -v "_BeginAt|TODO" |sort -u |wc -l)"
		
		declare -p strFlCfg strMapNm strMapSector strFlMapAdds strFlRedo nSpawnCount nSpawnMapAdds
		if [[ "$strMapNm" =~ .*-.* ]];then echo "ERROR: map name has '-'";exit 1;fi
		
		if $bRedoForce || [[ ! -f "$strFlMapAdds" ]] || [[ "$strFlRedo" -nt "$strFlMapAdds" ]] || ((nSpawnCount!=nSpawnMapAdds));then
			if((nRedoAllMultiThread>1));then
				FUNCwaitMtEnd "${#astrRedoAll[@]}" $nRedoAllMultiThread $iMTindex
				if ! $bRedoDryRun;then
					(launchappminimized --fast xterm -title "${strMTBN}${iMTindex}_${strMapNm}-${strMapSector}" -e bash -c "bRefreshMount=false '$0' -M '${strFlCfg}'; read -n 1 -t 3 -p ExitIn3s" & disown)
				fi
				((iMTindex++))&&:
			else
				echo "see nRedoAllMultiThread help"
				if ! $bRedoDryRun;then
					bRefreshMount=false "$0" -M "${strFlCfg}"
				fi
				
				: ${bDbgRedoAllButNot:=false} #help redo 1 only to catch failure
				if $bDbgRedoAllButNot;then exit;fi
			fi
		else
			echo "[INFO] To force recreate, remove '$strFlMapAdds' or see bRedoForce help"
		fi
	done
	FUNCwaitMtEnd "${#astrRedoAll[@]}" 1 $iMTindex
	FUNCrefreshMount
	exit
fi
	
#help @InfoID="Log flood Issue workaround" having to save many condumps and merge them (as they have a size limit) due to flooded unstoppable warn log messages, after merging them all there may happen several dup spawns, use this (it will turn all multine entry into a single line, sort it unique and restore it into multiline) ex.: egrep "^(gskSpawnHint|setpos|[+]*gskSummon|dummy|gskmsg)" condumpMerged.txt |sed -r -e 's@(gskSpawnHint).*@\1 @g' |tr -d '\n' |sed -r -e 's@gskSpawnHint@\n&@g'|sort -u |sed -r -e 's@setpos@\nsetpos@g' -e 's@mm_npc@\nmm_npc@g' -e 's@([+]*gskSummon)@\n\1@g' |sed -r -e 's@(.*)(Set the name of .*)$@\1@g' -e 's@(.*)(Unknown command: .*)$@\1@g' >condumpClean.txt; egrep "^map " condumpMerged.txt >>condumpClean.txt #Tho the best way is to just find a previous save where there is no flood on the log (as I couldnt determine the cause of the problem).
#help @InfoID="Spawining Issue" Sometimes it may be impossible to find a good location and rotation for you to stay and that will be correctly restored later. The tip is: just replace the rotation (setang) for a spawn that is failing, with a rotation that is working (dont move, just rotate until it works)!
#help @InfoID="Usage Info" you can edit just the CLEAN file if you know what you are doing
#help @InfoID="Usage Example" strFlCondump="gskmap_L00.cfg.condump_CLEAN.txt" ./createNpcSpawnSwitches.sh -c #first time you use a newly generated condump by the game
#help @InfoID="Usage Example" strFlCondump="gskmap_l02_b1-01_GuestHouse_OK.cfg.condump_CLEAN.txt" ./createNpcSpawnSwitches.sh -s "01_GuestHouse_OK" #setting the condump manually
#help @InfoID="Usage Example" ./createNpcSpawnSwitches.sh -m l02_b2 01_LowestBigRoom_OK #easiest for maintenance, auto detects existing cleaned condump
#help @InfoID="Usage Example" ./createNpcSpawnSwitches.sh -m L02_A "" #this is for a small map that has no need for sectors
#help @InfoID="Hint" when you find 2 or more crows, that is when you can apply the next gskmap morefoes (after you clean the room)
#help @InfoID="Hint" when you find a seagull, it means there is some secret in that wall/floor/ceiling etc, that can only be reached thru +gskMoveThruWall. Be sure to crouch before using it as the space behind the wall may only fit if you are crouched. Anyway it auto saves before you teleport so you can just reload. If the teleport doesnt work, come back later after you clean almost all foes spawned, it may be related to the extra lag they generate.

function FUNCmapCfg() { #ex.: gskmap_l02_b1-01_GuestHouse_OK.cfg
	local lstr="gskmap_${1}"
	if [[ -n "${2}" ]];then
		lstr+="-${2}"
	fi
	lstr+=".cfg"
	echo "$lstr"
}

declare -A astrSpawnNpcFlags
function FUNCspawnFlags() { #help based on https://developer.valvesoftware.com/wiki/Npc_ministrider#Flags
	local lstrType="$1";shift #NPC OBJ
	local lbAddDefaults=true;if [[ "${1-}" == --nodefaults ]];then lbAddDefaults=false;shift;fi
	
	if [[ "$lstrType" == NPC ]];then
		local lastrFlags=()
		local lstrFlagsTmp="${astrSpawnNpcFlags[${lstrSummonCmd}]-}"
		if [[ -n "$lstrFlagsTmp" ]];then
			lastrFlags=(${lstrFlagsTmp}) #no doublequotes will expand in many entryes thru spaces
		else
			lastrFlags=("${@-FS_None}")
			#if [[ -z "${lastrFlags[*]}" ]];then
			if $lbAddDefaults;then
				local lstrSleep=FS_SLEEP;
				if $bIsNpc;then
					if $bSpawnNpcsAwake;then
						lstrSleep=""
					fi
				fi
				
				mapfile -t lastrFlags < <(echo "${lastrFlags[*]} ${lstrSleep} FS_FALL FS_QUIET" |tr ' ' '\n' |egrep -v "^$" |sort -u)
			fi
		fi
		mapfile -t lastrFlags < <(echo "${lastrFlags[*]} FS_FadeCorpse" |tr ' ' '\n' |sort -u) #FS_FadeCorpse is engine limitations wise
		#declare -p lstrFlagsTmp lstrSummonCmd astrSpawnNpcFlags lastrFlags >&2 
		
		#fi
		#while [[ $# -gt 0 ]];do
		local lnFlags=0
		for lstrFlagAdd in "${lastrFlags[@]}";do
			if [[ -z "$lstrFlagAdd" ]];then continue;fi
			case "$lstrFlagAdd" in # Flag Spawn (flags for spawning)
				FS_None) ((lnFlags+=0))&&: ;; # dummy helper
				FS_SLEEP) ((lnFlags+=1))&&: ;; # if NPC will only enable AI after the player sees it. wont detect player if player dont see it. May be good to create enemies with each other that will only fight after we see them! May also easy on CPU? But FS_FALL will work as soon player sees it? #### if objects, will put physics into sleep state so FS_FALL wont work even after player seeing it...
				FS_QUIET) ((lnFlags+=2))&&: ;; #initially quiet until in rage, excellent for surprises
				FS_FALL) ((lnFlags+=4))&&: ;; #initially fall instead of teleport to ground
				FS_FallSliding) ((lnFlags+=8))&&: ;; # what this actually really does??? drop health kit? NO. fall but checks boundary, may be better? NO #FS_FallSliding does nothing, keep as just an idea :( it did not help when spawning facehuggers while aiming at the wall (only in-game but fails on mapadds many times)
				FS_DumbAI) ((lnFlags+=16))&&: ;; # sees less peripherallically and moves far less easily but saves CPU and RAM
				FS_SquadLeader) ((lnFlags+=32))&&: ;; #???
				FS_WaitScript) ((lnFlags+=128))&&: ;; # NPC stays idle waiting an script end
				FS_LongRangeView) ((lnFlags+=256))&&: ;; #Increases sight and ranged attack distance (up to 6,000 units).
				FS_FadeCorpse) ((lnFlags+=512))&&: ;; # THIS IS ULTIMATE IMPORTANT USE ALWAYS! helps grant savegame will not overflow. But doesnt work!?!?!?!?!?
				FS_AIalwaysActive) ((lnFlags+=1024))&&: ;; #no matter where NPC is, will use full AI thinking, good for bosses
				FS_TemplateNPC) ((lnFlags+=2048))&&: ;; #wont spawn, becomes template for npc_template_maker
				FS_AvoidPlayerPath) ((lnFlags+=4096))&&: ;; #wont push the player
				FS_DontDropWeapons) ((lnFlags+=8192))&&: ;; #wont drop equipped weapon
				FS_TANK) ((lnFlags+=16384))&&: ;; #cant be pushed
				FS_NoIgnitable) ((lnFlags+=524288))&&: ;; #wont catch fire
				*) FUNCexit 1 "unrecognized (not implemented here?) spawnflag '$lstrFlagAdd'";;
			esac
		done
	elif [[ "$lstrType" == OBJ ]];then
		local lastrFlags=("${@-FSO_None}")
		if $lbAddDefaults;then
			mapfile -t lastrFlags < <(echo "${lastrFlags[*]} FSO_INTERACTIVE" |tr ' ' '\n' |egrep -v "^$" |sort -u)
		fi
		mapfile -t lastrFlags < <(echo "${lastrFlags[*]}" |tr ' ' '\n' |sort -u)
		#fi
		#while [[ $# -gt 0 ]];do
		local lnFlags=0
		for lstrFlagAdd in "${lastrFlags[@]}";do
			if [[ -z "$lstrFlagAdd" ]];then continue;fi
			case "$lstrFlagAdd" in # Flag Spawn (flags for spawning)
				FSO_None) ((lnFlags+=0))&&: ;; # dummy helper
				FSO_INITFROZEN) ((lnFlags+=1))&&: ;; # only when spawning physics will freeze, so wont fall or accomodate on terrain
				FSO_CANTMOVE) ((lnFlags+=2))&&: ;; # cannot be moved
				FSO_DEBRIS) ((lnFlags+=4))&&: ;; # pass thru, not a physical barrier
				FSO_INTERACTIVE) ((lnFlags+=256))&&: ;; # can be pickup or activated
				*) FUNCexit 1 "unrecognized (not implemented here?) spawnflag '$lstrFlagAdd'";;
			esac
		done
	else
		FUNCexit 1 "invalid lstrType='${lstrType}'"
	fi
	
	echo "$lnFlags"
	return 0
}

function FUNCsectionID() { # a wrong beginAt (less than the real begin one) just means some spawn command was not supported yet and was commented out there
	echo "gskSpawn_${lstrUseThisSector}_BeginAt$(printf %03d ${1})" #Spawner Section Begin At Target
}

: ${nSpawnTriggerLinkedLimit:=16} #help max simultaneous (instantaneous) spawns, min 1
function FUNCappendToSpawnTrigger() {
	#if [[ -z "${strSpawnTriggerLine}" ]] || [[ -z "${strSpawnTriggerAtID}" ]];then return 0;fi
	if [[ -z "${strSpawnTriggerAtID}" ]];then return 0;fi
	
	local lbCreateNewSection=true
	local liTargetIndex=0
	local lnSTTemplateBeginIndex=0
	
	#TODO remove these 4 lines later
	#local lstrSTRegex="^gskSpawnTriggerID\s*([0-9]*)\s*([a-zA-Z0-9_-]*)\s*[^,]*(.*)"
	#local lstrLogicRelayID="$(         echo "$strSpawnTriggerLine" |tr -d '"\r' |sed -r -e "s@${lstrSTRegex}@\1@g")"
	#local lstrLogicRelayOnTrigger="$(  echo "$strSpawnTriggerLine" |tr -d '"\r' |sed -r -e "s@${lstrSTRegex}@\2@g")"
	#local lstrLogicRelaySpawnParams="$(echo "$strSpawnTriggerLine" |tr -d '"\r' |sed -r -e "s@${lstrSTRegex}@\3@g")"&&: #ignored
		
	if [[ -n "$strSpawnTriggerAtID" ]];then
		lstrLogicRelayID="$strSpawnTriggerAtID"
	fi
	if [[ -n "$strSpawnTriggerType" ]];then
		lstrLogicRelayOnTrigger="$strSpawnTriggerType"
	fi

	local lstrSTSectionID="$(FUNCsectionID ${liTargetIndex})"
	local lnSTTemplateBeginSection=0
	
	declare -A laSpawnParams # ",ForceSpawn,,0,-1,1,"
	laSpawnParams[InputAction]="ForceSpawn"
	laSpawnParams[InputParamOverride]=""
	laSpawnParams[MaxRefires]=${iSpawnMaxRespawns} # -1 is unlimited. 0 is fire only once (no RE-spawns, just spawn)? so 1 is one refire total 2 fires? But 1 seems to allow only one spawning call?
	laSpawnParams[Active]=1
	laSpawnParams[Comment]=""
	: ${strSpawnMode:=""} #
	if [[ "$fSpawnDelayIncrement" != "0.0" ]];then
		nSpawnTriggerLinkedLimit=1
	fi
	fSpawnDelayCurrent="${fSpawnDelayInitial}"
	while true;do
		laSpawnParams[TargetName]="${lstrSTSectionID}"
		fSpawnDelayCurrent="$(printf %.3f $(bc <<< "${fSpawnDelayCurrent} + ${fSpawnDelayIncrement}"))"
		#declare -p fSpawnDelayCurrent >&2
		laSpawnParams[DelaySecs]="$fSpawnDelayCurrent"
		lstrLogicRelaySpawnParams="${laSpawnParams[TargetName]},${laSpawnParams[InputAction]},${laSpawnParams[InputParamOverride]},${laSpawnParams[DelaySecs]},${laSpawnParams[MaxRefires]},${laSpawnParams[Active]},${laSpawnParams[Comment]}"

		#if((lnSTTemplateBeginSection>0));then
		if $lbCreateNewSection;then
			#help KEEPINFO: "OnStartTouch" should be nested inside "connections" (like: ```... "connections" { "OnStartTouch" ...```), but it seems  that everything starting with "On" automatically goes into "connections" so no need to provide the nesting here!
#				"'"${lstrLogicRelayOnTrigger}"'" "'"${lstrSTSectionID}${lstrLogicRelaySpawnParams}"'"
			echo '
		"modify:entity"
		{
			"TargetMarkers"
			{
				"id"	"'"${lstrLogicRelayID}"'"
			}
			"add:key"
			{
				"'"${lstrLogicRelayOnTrigger}"'" "'"${lstrLogicRelaySpawnParams}"'"
			}
		}
		' >>"${strFlMapadds}"
		
			echo '
		"add:entity"
		{
			"classname" "point_template"
			"combinability" "1"
			"spawnflags" "2"
			"targetname" "'"${lstrSTSectionID}"'"
			"origin" "0 0 0"
		}' >>"${strFlMapadds}"
			#lstrSpawnTriggerAtID="${lstrSTSectionID}"
			lnSTTemplateBeginIndex=1
			
			lbCreateNewSection=false
		#else
			#lstrSpawnTriggerAtID="${strSpawnTriggerAtID}"
			##lnSTTemplateBeginIndex=$nSpawnTriggerTemplateBeginIndex
		fi
		
		echo '
		"modify:entity"
		{
			"TargetMarkers"
			{
				"targetname"	"'"${lstrSTSectionID}"'"
			}
			"add:key"
			{
		' >>"${strFlMapadds}"
		
		#local li
		local lstrTargetName
		local lnSTTemplateIndex=$lnSTTemplateBeginIndex
		while true;do
			if((liTargetIndex == ${#astrTriggeredSpawnerTargetNameList[@]}));then break;fi #no more targets to spawn
			
			lstrTargetName="${astrTriggeredSpawnerTargetNameList[$liTargetIndex]}"
			((liTargetIndex++))&&:
			
			echo '
				"Template'"$(printf %02d $lnSTTemplateIndex)"'" "'"${lstrTargetName}"'"' >>"${strFlMapadds}"
			
			if((lnSTTemplateIndex==nSpawnTriggerLinkedLimit));then #not greater than limit because the last slot will be used to link the next section
				if((liTargetIndex == ${#astrTriggeredSpawnerTargetNameList[@]}));then break;fi #no more targets to spawn
				
				lstrSTSectionID="$(FUNCsectionID ${liTargetIndex})" #for next section
				#lstrTargetName="$lstrSTSectionID"
				lbCreateNewSection=true
				break
			fi
			
			((lnSTTemplateIndex++))&&:
		done
		
		echo '
			}
		}' >>"${strFlMapadds}"
		
		if ! $lbCreateNewSection;then break;fi
	done
}

astrTriggeredSpawnerTargetNameList=()

function FUNCentityName() {
	echo "gskSpawn_${lstrUseThisSector}_${strCount}"
}

function FUNCexplosionData() {
	#helpKeep trapsecret 2 seems to work. no need to add some kind of weak dim highlight
	#helpKeep FS_FALL doesnt seem to work, they stay floating and prevent stepping over to explode?
	#TODO? increate health or decreate physdamagescale to let drop without exploding?
	#helpKeep spawnflags 257 FS_LongRangeView FS_SLEEP is mandatory or it wont work as land mine.
	echo '
			"physdamagescale" "1.0"
			"ExplodeDamage" "3500"
			"ExplodeRadius" "100"
			"trapsecret" "2"
			"disableshadows" "0"
			"damagetype" "0"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ --nodefaults FSO_INTERACTIVE FSO_INITFROZEN $*)"'" //frozen to  prevent they all spawn and explode just after
			"health" "1"
			'
	# could be randomly poison(with initial big damage), ice/freeze, fire, electricity..
	#What are these found at vmf files???
	#damagetype" "16384"
	#DamageType" "256"
	#damagetype" "262144"
	#damagetype" "32"
	#damagetype" "4"
	#damagetype" "8"
}

function FUNCprepareFireTrap() { #this works but you have to kick the oil jar
	local lstrFireTrapTriggeredName="$1";shift
	#TODO cr_skel_crane cant be properly aimed when trowing, it also misses even if there is a target... only thru telekinesys it works well. May be create a qct for cranes that use little mana like 1, and can only be used if nearby
	echo '
		"add:entity"
		{
			"combinability" "1"
			"skin" "0"
			"disableshadows" "0"
			"combinetarget1enable" "1"
			"combinetarget2enable" "1"
			"combinetarget3enable" "1"
			"combinetarget4enable" "1"
			"combinetarget5enable" "1"
			"PerformanceMode" "0"
			"pressuredelay" "0"
			"mindxlevel" "0"
			"maxdxlevel" "0"
			"minhealthdmg" "0"
			"shadowcastdist" "0"
			"nodamageforces" "0"
			"inertiaScale" "1.0"
			"massScale" "0"
			"damagetoenablemotion" "0"
			"forcetoenablemotion" "0"
			"fademindist" "500"
			"fademaxdist" "700"
			"fadescale" "1"
			"combinetarget6enable" "1"
			"combinetarget7enable" "1"
			"combinetarget8enable" "1"
			"combinetarget9enable" "1"
			"combinetarget10enable" "1"
			"UseSpeedToCalculateSoundVolume" "1"
			
			"classname" "prop_physics"
			"model" "models/props/debris/skeleton/cr_skel_crane.mdl"
			"targetname" "'"${lstrFireTrapTriggeredName}"'"
			"origin" "'"${anTargetPosXYZ[x]} ${anTargetPosXYZ[y]} ${anTargetPosXYZ[z]}"'"
			"angles" "'"$(( $(FUNCpredictableRandom X${nTrapCount}) % 45))"' '"$(( ($(FUNCpredictableRandom Y${nTrapCount}) % 360) - 180))"' '"$(( $(FUNCpredictableRandom Z${nTrapCount}) % 45 ))"'"
			'"$(FUNCexplosionData)"'
		}
		'
		#models/props/furnitures/gob/L6_jar_oil/L6_jar_oil.mdl
		#models/items/provisions/bread01/bread01_raw.mdl
}	

function FUNCprepareFireTrapBoxCollider() { #TODO THIS DOES NOT WORK, the solid box collider seems to not spawn
	local lstrFireTrapTriggeredName="$1";shift
	
	#"origin" "-2938 -12916 -216"
	#"origin" "-3060 -12266 -172.5"
	
	#declare -p anTargetPosXYZ >&2
	local lnXdfs=-122 #displacementFromSpellEntity (this make make no difference tho...)
	local lnXSz=72
	local lnXSzHalf=$((lnXSz/2))&&:
	local lPosX1=$((${anTargetPosXYZ[x]}-lnXSzHalf+lnXdfs))&&:
	local lPosX2=$((${anTargetPosXYZ[x]}+lnXSzHalf+lnXdfs))&&:
	
	local lnYdfs=650
	local lnYSz=34
	local lnYSzHalf=$((lnYSz/2))&&:
	local lPosY1=$((${anTargetPosXYZ[y]}-lnYSzHalf+lnYdfs))&&:
	local lPosY2=$((${anTargetPosXYZ[y]}+lnYSzHalf+lnYdfs))&&:
	
	local lnZdfs=44
	local lnZSz=116
	local lnZSzHalf=$((lnZSz/2))&&:
	local lPosZ1=$((${anTargetPosXYZ[z]}-lnZSzHalf+lnZdfs+lnYDisplacement))&&:
	local lPosZ2=$((${anTargetPosXYZ[z]}+lnZSzHalf+lnZdfs+lnYDisplacement))&&:
	
	local lstrSolidSides='
				side
				{
					"plane" "('"${lPosX2}"' '"${lPosY1}"' '"${lPosZ2}"') ('"${lPosX2}"' '"${lPosY1}"' '"${lPosZ1}"') ('"${lPosX1}"' '"${lPosY1}"' '"${lPosZ1}"')"
					"material" "TOOLS/TOOLSTRIGGER"
					"uaxis" "[-1 0 0 32.5385] 0.26"
					"vaxis" "[0 0 -1 26] 0.31"
					"rotation" "0"
					"lightmapscale" "16"
					"smoothing_groups" "0"
				}
				side
				{
					"plane" "('"${lPosX1}"' '"${lPosY2}"' '"${lPosZ2}"') ('"${lPosX1}"' '"${lPosY2}"' '"${lPosZ1}"') ('"${lPosX2}"' '"${lPosY2}"' '"${lPosZ1}"')"
					"material" "TOOLS/TOOLSTRIGGER"
					"uaxis" "[-1 0 0 0] 0.25"
					"vaxis" "[0 0 -1 -16] 0.25"
					"rotation" "0"
					"lightmapscale" "16"
					"smoothing_groups" "0"
				}
				side
				{
					"plane" "('"${lPosX1}"' '"${lPosY1}"' '"${lPosZ2}"') ('"${lPosX1}"' '"${lPosY1}"' '"${lPosZ1}"') ('"${lPosX1}"' '"${lPosY2}"' '"${lPosZ1}"')"
					"material" "TOOLS/TOOLSTRIGGER"
					"uaxis" "[0 1 0 -24] 0.25"
					"vaxis" "[0 0 -1 -8] 0.25"
					"rotation" "0"
					"lightmapscale" "16"
					"smoothing_groups" "0"
				}
				side
				{
					"plane" "('"${lPosX2}"' '"${lPosY2}"' '"${lPosZ2}"') ('"${lPosX2}"' '"${lPosY2}"' '"${lPosZ1}"') ('"${lPosX2}"' '"${lPosY1}"' '"${lPosZ1}"')"
					"material" "TOOLS/TOOLSTRIGGER"
					"uaxis" "[0 1 0 -30.2279] 0.26"
					"vaxis" "[0 0 -1 58.452] 0.31"
					"rotation" "0"
					"lightmapscale" "16"
					"smoothing_groups" "0"
				}
				side
				{
					"plane" "('"${lPosX2}"' '"${lPosY1}"' '"${lPosZ2}"') ('"${lPosX1}"' '"${lPosY1}"' '"${lPosZ2}"') ('"${lPosX1}"' '"${lPosY2}"' '"${lPosZ2}"')"
					"material" "TOOLS/TOOLSTRIGGER"
					"uaxis" "[1 0 0 -40] 1"
					"vaxis" "[0 -1 0 -10] 1"
					"rotation" "0"
					"lightmapscale" "16"
					"smoothing_groups" "0"
				}
				side
				{
					"plane" "('"${lPosX2}"' '"${lPosY2}"' '"${lPosZ1}"') ('"${lPosX1}"' '"${lPosY2}"' '"${lPosZ1}"') ('"${lPosX1}"' '"${lPosY1}"' '"${lPosZ1}"')"
					"material" "TOOLS/TOOLSTRIGGER"
					"uaxis" "[1 0 0 -40] 1"
					"vaxis" "[0 -1 0 -2] 1"
					"rotation" "0"
					"lightmapscale" "16"
					"smoothing_groups" "0"
				}
				'
	
	local lstrTargetName="${lstrFireTrapTriggeredName}_ColliderBox_TODO_SolidBoxWontSpawn"
	
	echo '
		"add:entity"
		{
			"classname" "trigger_once"
			"combinability" "1"
			"trapsecret" "2"
			"StartDisabled" "0"
			"spawnflags" "1"
			"targetname" "'"${lstrTargetName}"'"
			"origin" "'"${anTargetPosXYZ[x]} ${anTargetPosXYZ[y]} ${anTargetPosXYZ[z]}"'"
			connections
			{
				"OnStartTouch" "'"${lstrFireTrapTriggeredName}"',CastSpell,,0,-1,1,"
			}
			solid
			{
				'"${lstrSolidSides}"'
			}
		}
		'
	
	################# TODO
	################# it seems to not be adding the solid data???
	################# trying thru "add:solid" (but I dont know if that command even exists, was it implemented at mapadds functionality?)
	################# this was removed from above "add:entity"
	###		solid
	###		{
	######### the solid sides below
	###		}
	echo '
		"modify:entity"
		{
			"TargetMarkers"
			{
				"targetname"	"'"${lstrTargetName}"'"
			}
			"add:solid"
			{
				'"${lstrSolidSides}"'
			}
		}
		'
	
	########## HELPkeep the connections are applied thru modify:entity ###############
	########## this was removed from add:entity above
	###connections
	###{
	###	"OnStartTouch" "'"${lstrFireTrapTriggeredName}"',CastSpell,,0,-1,1,"
	###}
	echo '
		"modify:entity"
		{
			"TargetMarkers"
			{
				"targetname"	"'"${lstrTargetName}"'"
			}
			"add:key"
			{
				"OnStartTouch" "'"${lstrFireTrapTriggeredName}"',CastSpell,,0,-1,1,"
			}
		}
		'
}

nUndeadCount=0
nSkeletonPartCount=0
nTrapCount=0
function FUNCpredictableRandom() { #this way it will be predictable random based on the mapadds filename name and some extra text and can also be a count index value
	: ${strRandomSeedText:="DMMMGskModsPlusVAlpha896"} #help using this and recreating all mapadds, will make it all predictable random but in a different way. Good before a new run thru.
	printf %d "0x$(crc32 <(echo "${strRandomSeedText}${strFlMapadds}${1}"))"
}
function FUNCmapadds() {
	local lstrSummonCmd="$1";shift
	
	bIsNpc=false
	
	#((anTargetPosXYZ[z]+=1))&&: #height (this fix is needed?)
	anTargetPosXYZ[z]="$(bc <<< "${anTargetPosXYZ[z]}+1")" #height (this fix is needed?)
	
	((anTargetAngXYZ[y]+=180))&&: #rotation look at dir, inverse of where player is looking at when spawned it 
	if((anTargetAngXYZ[y]>180));then anTargetAngXYZ[y]=$((${anTargetAngXYZ[y]}-360));fi
	
	local lstrFlAddTmp="$(mktemp)"
	
	local lstrTargetName="$(FUNCentityName)"
	
			#//"spawnflags"  "'"$(FUNCspawnFlags)"'"
	echo '
		"add:entity"
		{
			"targetname"  "'"${lstrTargetName}"'"  //'"${lstrSummonCmd}"'
			"origin"      "'"${anTargetPosXYZ[x]} ${anTargetPosXYZ[y]} ${anTargetPosXYZ[z]}"'"
			"angles"      "'"${anTargetAngXYZ[x]} ${anTargetAngXYZ[y]} ${anTargetAngXYZ[z]}"'"
			"physdamagescale" "1.0"
			"radiusforrandomattitude" "500"
' >>"$lstrFlAddTmp"

	local lbCommentOut=false
	local lnYDisplacement=0
	local lstrIgnore=""
	local lstrAddEntityExtra=""
	#: ${bSpawnNpcsAwake=false} #help
	case "${lstrSummonCmd}" in
		"+gskSummonGuard")
			bIsNpc=true
			echo '
			"classname"   "npc_human_guard"
			"model" "models/npc/guard/npc_guard.mdl"
			"additionalequipment" "weapon_arx_short_sword"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;; 
		"+gskSummonGuardMini")
			bIsNpc=true
			lnYDisplacement=5
			echo '
			"classname"   "npc_human_guard"
			"model" "models/npc/guard/npc_guard_shrinked.mdl"
			//"model" "models/npc/guard/npc_guard.mdl"
			//does this even exist? "modelscale" "0.30"
			//fail too "scale" "0.30"
			//this just drops near him "additionalequipment" "weapon_arx_short_sword"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;; 
		"+gskSummonGuardBow")
			bIsNpc=true
			echo '
			"classname"   "npc_human_guard_bow"
			"model" "models/npc/guard/npc_guard.mdl"
			"additionalequipment" "weapon_arx_short_sword"
			"rangeweapon" "weapon_arxcrossbow"
			"QuiverModel" "models/items/weapons/Quiver_guard/quiver_guard.mdl"
			"QuiverAmmo" "8"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;; 
		"+gskSummonGuardShield")
			bIsNpc=true
			echo '
			"classname"   "npc_human_guard_bow"
			"model" "models/npc/guard/npc_guard.mdl"
			"additionalequipment" "weapon_arx_short_sword"
			"additionalshield" "weapon_mm_shield_guard"
			//"rangeweapon" "weapon_arxcrossbow" //he cant shoot while the shield is on his hand
			//"QuiverModel" "models/items/weapons/Quiver_guard/quiver_guard.mdl"
			//"QuiverAmmo" "8"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;; 
		"+gskSummonWizard") #mm_npc_create_wizard
			bIsNpc=true
			echo '
			"classname"   "npc_wizard"
			"model" "models/NPC/Wizard/Npc_Wizard.mdl"
			"additionalequipment" "weapon_mm_staff_wood"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView FS_AvoidPlayerPath)"'"' >>"$lstrFlAddTmp"
			;; 
		"+gskSummonVillager")
			bIsNpc=true
			echo '
			"classname"   "npc_villager_male"
			"model" "models/NPC/villager_male/Npc_Villager_Male.mdl"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding)"'"' >>"$lstrFlAddTmp"
			;; 
		"+gskSummonVillagerFem")
			bIsNpc=true
			echo '
			"classname"   "npc_villager_female"
			"model" "models/NPC/villager_female/Npc_Villager_Female.mdl"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_Leanna|"gskSummonDevLeanna") #mainly for challenge maps where you save her in the end, not meant for normal gameplay. 
			#TODO: I cant find a way to let her attack/defend self, so upped HP to 10000
			bIsNpc=true
			echo '
			"classname" "npc_Leanna"
			"model" "models/NPC/Leanna/Npc_Leanna.mdl"
			"health" "10000"
			"healthreferencevalue" "10000"
			"UseSpeak" "1"
			"squadname" "humain" //seems to be player squad to control them 
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView FS_NoIgnitable FS_AvoidPlayerPath)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_cyclope|"gskSummonDevCyclope") #mainly for challenge maps where you save her in the end, not meant for normal gameplay.
			# cyclope and cyclope_undead are visually identical, but undead has more HP, so I will just use the undead version
			bIsNpc=true
			echo '
			//"classname" "npc_cyclope"
			//"model" "models/NPC/cyclope/npc_cyclope.mdl"
			"classname" "npc_cyclope_undead"
			"model" "models/NPC/cyclope_undead/npc_cyclope_undead.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_necro_guard_bow|"gskSummonNecroGuardBow")
			bIsNpc=true
			echo '
			"classname"   "npc_necro_guard_bow"
			"model" "models/npc/Necroguard/npc_necroguard.mdl"
			"additionalequipment" "weapon_arx_short_sword"
			"rangeweapon" "weapon_arxcrossbow"
			"QuiverModel" "models/items/weapons/Quiver_guard/quiver_guard.mdl"
			"QuiverAmmo" "12"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;; 
		mm_npc_create_necro_guard_shield|"gskSummonNecroGuardShield")
			bIsNpc=true
			echo '
			"classname"   "npc_necro_guard"
			"model" "models/npc/Necroguard/npc_necroguard.mdl"
			"additionalequipment"	"weapon_arx_short_sword"
			"additionalshield" "weapon_mm_shield_necroguard"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_necro_guard|"gskSummonNecroGuard")
			bIsNpc=true
			echo '
			"classname"   "npc_necro_guard"
			"model" "models/npc/Necroguard/npc_necroguard.mdl"
			"additionalequipment"	"weapon_arx_short_sword"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_necromancer|"gskSummonNecromancer")
			bIsNpc=true
			echo '
			"classname" "npc_necromancer_lord"
			"model" "models/NPC/Necromancer/Npc_necromancer.mdl"
			"additionalequipment" "weapon_mm_staff_combat"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_necromancer_lord|"+gskSummonNecromancerLord")
			bIsNpc=true
			echo '
			"classname" "npc_necromancer_lord"
			"model" "models/NPC/necromancer_lord/npc_necromancer_lord.mdl"
			"additionalequipment" "weapon_mm_hook"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			#"weaponmodel" "models/Items/Weapons/hook/hook.mdl"
			;;
		mm_npc_create_goblin|"gskSummonGoblin")
			bIsNpc=true
			echo '
			"classname" "npc_goblin"
			"model" "models/NPC/goblin/npc_goblin.mdl"
			"additionalequipment" "weapon_arxclub"
			"additionalshield" "weapon_mm_shield_gob"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_orc_sword|"gskSummonOrcSword")
			bIsNpc=true
			echo '
			"classname" "npc_orc_sword"
			"model" "models/NPC/orc/npc_orc.mdl"
			"additionalequipment" "weapon_arxorccleaver"
			"additionalhelmet" "weapon_arxhelmet"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_orc_sword_bow|"gskSummonOrcSwordBow")
			bIsNpc=true
			echo '
			"classname" "npc_orc_bow"
			"model" "models/NPC/orc/npc_orc.mdl"
			"additionalequipment" "weapon_arxcrossbow"
			"additionalhelmet" "weapon_arxhelmet"
			"OrnamentModel" "models/items/weapons/Quiver_Orc/quiver_orc.mdl"
			"OrnamentAttachment" "Quiver"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_orc_sword_shield|"+gskSummonOrcSwordShield")
			bIsNpc=true
			echo '
			"classname" "npc_orc"
			"model" "models/NPC/npc_orc/npc_orc.mdl"
			"additionalequipment" "weapon_arxorccleaver"
			"additionalhelmet" "weapon_arxhelmet"
			"additionalshield" "weapon_mm_shield_orc"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_lich|"gskSummonLich")
			bIsNpc=true
			echo '
			"classname" "npc_lich"
			"model" "models/NPC/lich/npc_lich.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_lich_king|"+gskSummonLichKing")
			bIsNpc=true
			echo '
			"classname" "npc_lich_king"
			"model" "models/NPC/lich_king/npc_lich_king.mdl"
			"additionalhelmet" "weapon_mm_helmet_lichcrown"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_servant_specter|"gskSummonSpecter")
			bIsNpc=true
			echo '
			"classname" "npc_servant_specter"
			"model" "models/NPC/servant_specter/npc_servant_specter.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_FallSliding FS_LongRangeView)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_undead|"gskSummonUndead")
			bIsNpc=true
			echo '
			"classname" "npc_undead"
			"model" "models/NPC/Undead/Npc_undead.mdl"
			"SmellRadius" "300"
			"spawnflags"  "'"$(FUNCspawnFlags NPC FS_TANK)"'"' >>"$lstrFlAddTmp"
			
			local lnUnBurrowChance=1.0 # if 1.0 means allow burrow 100%? then -1 means what????
			local lnUnBurrowRadius=200 # 10000 to spawn standing on the ground as soon as possible... Is it a raycast ??? I mean, wont trigger if player is behind a wall from it?
			
			if((nUndeadCount%3 <= 1));then # '0' '1' bury 66% of the configured to spawn, others '2'
				#lnUnBurrowChance=1.0
				lnUnBurrowRadius=200
			else
				#lnUnBurrowChance=-1
				lnUnBurrowRadius=10000
			fi
			
			if ! $bAllowBurrow;then
				#lnUnBurrowChance=-1
				lnUnBurrowRadius=10000
			fi
			
			echo '
			"UnburrowRadius" "'"${lnUnBurrowRadius}"'"
			"UnburrowChanceOverride" "'"${lnUnBurrowChance}"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_spider|"gskSummonSpiderRegular")
			bIsNpc=true
			lnYDisplacement=7
			echo '
			"classname" "npc_spider_regular"
			"model" "models/NPC/Spider_Regular/Npc_Spider_Regular.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_spider_mini|"gskSummonSpiderMini")
			bIsNpc=true
			lnYDisplacement=5
			echo '
			"classname" "npc_spider_mini"
			"model" "models/NPC/spider_mini/Npc_spider_mini.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonPotionMana")
			lnYDisplacement=5
			echo '
			"classname" "item_potion_mana"
			"model" "models/items/provisions/potions/Mana_potion.mdl"
			"angles"      "'"0 ${anTargetAngXYZ[y]} 0"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonPotionLife")
			lnYDisplacement=5
			echo '
			"classname" "item_potion_life"
			"model" "models/items/provisions/potions/Life_potion.mdl"
			"angles"      "'"0 ${anTargetAngXYZ[y]} 0"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonPotionStone")
			lnYDisplacement=5
			echo '
			"classname" "item_potion_stone"
			"model" "models/items/provisions/potions/stone_potion.mdl"
			"angles"      "'"0 ${anTargetAngXYZ[y]} 0"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonPotionCurePoison")
			lnYDisplacement=5
			echo '
			"classname" "item_potion_cure_poison"
			"model" "models/items/provisions/potions/cure_poison_potion.mdl"
			"angles"      "'"0 ${anTargetAngXYZ[y]} 0"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonScroll"*|"+gskSummonScroll"*)
			# ex.: gskSummonScrollFireTrap becomes item_loot_scroll_fire_trap
			local lstrClassName="${lstrSummonCmd}"
			lstrClassName="${lstrClassName#+}"
			lstrClassName="${lstrClassName#gskSummonScroll}"
			lstrClassName="item_loot_scroll$(echo "${lstrClassName}" |sed -r -e 's@[A-Z]@_&@g' |tr '[:upper:]' '[:lower:]')"
			#case "${lstrSummonCmd%gskSummonScroll}" in
				#*) strClassName+="$(echo "${lstrSummonCmd%gskSummonScroll}" |tr '[:upper:]' '[:lower:]')";;
			#esac
			lnYDisplacement=5
			echo '
			"classname"   "'"${lstrClassName}"'"
			"angles"      "'"0 ${anTargetAngXYZ[y]} 0"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonSword") # is bugging, not spawning correctly, unequipable
			lstrIgnore="UnnecessaryAsPlayerCanSummon"
			lnYDisplacement=10
			echo '
			"classname" "prop_physics"
			"model" "models/Items/Weapons/Sword_short/Sword_short.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonWeaponBow") # is bugging, not spawning correctly, unequipable. weapon_arxcrossbow
			lstrIgnore="UnnecessaryAsPlayerCanSummon"
			lnYDisplacement=10
			echo '
			"classname" "prop_physics"
			"model" "models/Items/Weapons/Bow_classic/Bow_classic.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonStaff") # is bugging, not spawning correctly, unequipable
			lstrIgnore="UnnecessaryAsPlayerCanSummon"
			lnYDisplacement=10
			echo '
			"classname" "prop_physics"
			"model" "models/Items/Weapons/staff_wood/staff_wood.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonClub") # is bugging, not spawning correctly, unequipable
			lstrIgnore="UnnecessaryAsPlayerCanSummon"
			lnYDisplacement=10
			echo '
			"classname" "prop_physics"
			"model" "models/Items/Weapons/Club/Club.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonCoin")
			echo '
			"classname" "prop_physics"
			"model" "models/items/jewels/money/money02.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonTorch") #TODO test, shall be gskSummonDev... or gskSummonSim(simulated)... ?
			echo '
			"classname" "env_torch"
			"health" "30"
			"firesize" "40"
			"fireattack" "4"
			"firetype" "0"
			"ignitionpoint" "32"
			"damagescale" "1.0"
			"combinability" "1"
			"trapsecret" "0"
			"torchsound" "Fire_Loop_Torch"
			"spawnflags" "29"' >>"$lstrFlAddTmp"
			;;
		"gskSummonCrow")
			bIsNpc=true
			echo '
			"classname" "npc_crow"
			"model" "models/npc/crow/npc_crow.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonDevSkillPointAdd")
			#TODO unable to make it self kill after a short time...
			if [[ -z "$strSpawnPlayerInputsTargetName" ]];then
				bWarnPlayerInputsNmNotSet=true
			fi
			bIsNpc=true
			echo '
			"classname" "npc_crow"
			"model" "models/npc/crow/npc_crow.mdl"
			
			"OnUser1"         "!Self,SetHealth,0,21,-1,1,killSelfAfterGivingSkillPoints"
			"OnTrigger"       "!Self,SetHealth,0,18,-1,1,killSelfAfterGivingSkillPoints"
			"OnSpawnNPC"      "'"${lstrTargetName}"',SetHealth,0,15,-1,1,killSelfAfterGivingSkillPoints" //FAILS
			"OnSpawnNPC"      "!Self,SetHealth,0,12,-1,1,killSelfAfterGivingSkillPoints"
			"OnEntitySpawned" "!Self,SetHealth,0,9,-1,1,killSelfAfterGivingSkillPoints"
			"OnTrue"          "!Self,SetHealth,0,6,-1,1,killSelfAfterGivingSkillPoints"
			"OnAwakened"      "!Self,SetHealth,0,3,-1,1,killSelfAfterGivingSkillPoints"
			
			"OnUser1"         "!Self,SetHealth,0,21,1,1"
			"OnTrigger"       "!Self,SetHealth,0,18,1,1"
			"OnSpawnNPC"      "'"${lstrTargetName}"',SetHealth,0,15,1,1"
			"OnSpawnNPC"      "!Self,SetHealth,0,12,1,1"
			"OnEntitySpawned" "!Self,SetHealth,0,9,1,1"
			"OnTrue"          "!Self,SetHealth,0,6,1,1"
			"OnAwakened"      "!Self,SetHealth,0,3,1,1"
			
			"OnDeath" "'"${strSpawnPlayerInputsTargetName}"',GiveSkillPoints,1,0,-1"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonSeagull")
			bIsNpc=true
			echo '
			"classname" "npc_seagull"
			"model" "models/npc/seagull/npc_seagull.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonPig")
			bIsNpc=true
			echo '
			"classname" "npc_pig"
			"model" "models/npc/pig/pig.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		mm_npc_create_facehugger|"gskSummonFacehugger")
			bIsNpc=true
			echo '
			"classname" "npc_facehugger"
			"model" "models/NPC/Facehugger/Npc_Facehugger.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonSimStoneLowBarrier") # below is has no mesh tho, looks bad.
			echo '
			"classname" "prop_physics"
			"model" "models/props/archi/l11/l11_coin.mdl"
			"fademindist" "800"
			"fademaxdist" "1200"
			"fadescale" "1"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonSim"*"_stool01") #hack simulated spawn of special useful things, see below at `"gskSummon_"*)` as this is replacing a food item. Check at _mods/SummonUsefulItems/content/cfg/gskSummonSimulatedThings.cfg the correct classname to use.
			echo '
			"classname" "item_food_leek03"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonSim"*"_barrel01") #hack simulated spawn of special useful things, see below at `"gskSummon_"*)` as this is replacing a food item. Check at _mods/SummonUsefulItems/content/cfg/gskSummonSimulatedThings.cfg the correct classname to use.
			echo '
			"classname" "item_food_bread02_row"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"' >>"$lstrFlAddTmp"
			;;
		"gskSummonDevNpcNavigatePoint") #helps NPCs navigate (mainly when converting multiplayer to singleplayer maps). TODO spawn something static not collider too to help know where they were placed already, may be a skull rotated weirdly? or the bread doug.
			local lnInfoNodeIdBegin=$((nSectorIndex*1000))&&:
			: ${nInfoNodeId:=${lnInfoNodeIdBegin}}
			((nInfoNodeId++))&&:
			echo '
			"classname" "info_node"
			"combinability" "1"
			"nodeid" "'"${nInfoNodeId}"'"
			' >>"$lstrFlAddTmp"
			;;
		"gskSummonDevTrapFireSC") # SpellCaster # is messed...
			lstrIgnore="MessedColliderBoxWontSpawn"
			lnYDisplacement=10
			# this is the spell caster firetrap
			echo '
			"targetname"  "'"${lstrTargetName}_TODO_SpellCasterFireTrapWontTriggerExplode"'"
			"classname" "env_entity_SpellCaster"
			"combinability" "1"
			"angles" "0 0 0"
			"target" "None"
			"spell" "7"
			"lifetime" "-1"
			"power" "1"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"
			' >>"$lstrFlAddTmp"
			# but the box collider wont spawn...
			lstrAddEntityExtra+="$(FUNCprepareFireTrapBoxCollider "$lstrTargetName")" #TODO this fails tho...
			lstrAddEntityExtra+="$(FUNCprepareFireTrap "$lstrTargetName")" #This works!!! but see below, is the same of gskSummonDevFireTrap
			;;
		"gskSummonDevTrapFire")
			echo '
			"inertiaScale" "1.0"
			"fademindist" "500"
			"fademaxdist" "700"
			"fadescale" "1"
			"classname" "prop_physics"
			"model" "models/props/debris/skeleton/cr_skel_crane.mdl"
			"angles" "'"$(( $(FUNCpredictableRandom X${nTrapCount}) % 45))"' '"$(( ($(FUNCpredictableRandom Y${nTrapCount}) % 360) - 180))"' '"$(( $(FUNCpredictableRandom Z${nTrapCount}) % 45 ))"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"
			'"$(FUNCexplosionData)"'
			' >>"$lstrFlAddTmp"
			((nTrapCount++))&&:
			;;
		"gskSummonDevTrapFireCeiling")
			lnYDisplacement=-20
			echo '
			"inertiaScale" "1.0"
			"fademindist" "500"
			"fademaxdist" "700"
			"fadescale" "1"
			"classname" "prop_physics"
			"model" "models/props/debris/skeleton/cr_skel_crane.mdl"
			"SetGravityScale" "0.5" //"SetVelocityScale" "0.5"
			"angles" "0 0 0"
			'"$(FUNCexplosionData)"' //it wont fall when spawning even with the flag enabled...
			"spawnflags"  "'"$(FUNCspawnFlags OBJ FSO_INTERACTIVE)"'" //this allows it to fall
			' >>"$lstrFlAddTmp"
			;;
		"gskSummonDevTrapMiniSpiderCeil") #// place flying mini spiders far from walls or they glue on it and their AI freezes stop working...
			bIsNpc=true
			lnYDisplacement=-200 # to never glue on ceiling to avoid freeze the AI (tho they may just fall and die if too high)
			echo '
			"classname" "npc_spider_mini" // if they fall from too high, they just die even with lower physics stuff
			"physdamagescale" "0.1" //useless?
			"SetGravityScale" "0.5" //useless?
			"SetVelocityScale" "0.5" //useless?
			"model" "models/NPC/spider_mini/Npc_spider_mini.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC --nodefaults FS_FALL FS_QUIET)"'"
			' >>"$lstrFlAddTmp"
			;;
		#"gskSummonDevTrapMiniSpidZL200") #(not good as too far from ground will just kill them...)
			#lnYDisplacement=-200
			#echo '
			#"classname" "npc_spider_mini" // below ceiling, if they fall from too high, they just die
			#"physdamagescale" "0.1" //useless?
			#"SetGravityScale" "0.5" //useless?
			#"model" "models/NPC/spider_mini/Npc_spider_mini.mdl"
			#"spawnflags"  "'"$(FUNCspawnFlags --nodefaults FS_FALL FS_QUIET)"'"' >>"$lstrFlAddTmp"
			#;;
		"gskSummonDevTrapMiniSpiderFly") #// place flying mini spiders far from walls or they glue on it and their AI freezes stop working...
			bIsNpc=true
			lnYDisplacement=200
			echo '
			"classname" "npc_spider_mini" // above ground, if they fall from too high, they just die
			"physdamagescale" "0.1" //useless when falling?
			"SetGravityScale" "0.5" //useless?
			"SetVelocityScale" "0.5" //useless?
			"model" "models/NPC/spider_mini/Npc_spider_mini.mdl"
			"spawnflags"  "'"$(FUNCspawnFlags NPC --nodefaults FS_FALL FS_QUIET)"'"
			' >>"$lstrFlAddTmp"
			;;
		"gskSummonDevSkeletonPart")
			local lstrSkelPartModel=""
			local lnRandomSkelPart="$(FUNCpredictableRandom ${nSkeletonPartCount})" #this way it wont just cycle thru parts, it will be predictable random based on the mapadds filename name, and as long new items are appended in the file, it will keep the predictable random data
			local lnRotationX=0
			local lnRotationY="$(( (lnRandomSkelPart%360) - 180))"
			local lnRotationZ=0
			#case "$((lnRandomSkelPart%6))" in
			case "$((lnRandomSkelPart%2))" in
				0) lstrSkelPartModel="models/props/debris/skeleton/cr_skel_thorax.mdl";;
				1)
					lstrSkelPartModel="models/props/debris/skeleton/cr_skel_crane.mdl"
					lnRotationX="$(( $(FUNCpredictableRandom X${nSkeletonPartCount}) % 45 ))"
					lnRotationZ="$(( $(FUNCpredictableRandom Z${nSkeletonPartCount}) % 45 ))"
					;;
				# these below are too small and similar in shape, the player may not see nor step over never..
				#2) lstrSkelPartModel="models/props/debris/skeleton/cr_skel_femurd.mdl";;
				#1) lstrSkelPartModel="models/props/debris/skeleton/cr_skel_radiusg.mdl";;
				#4) lstrSkelPartModel="models/props/debris/skeleton/cr_skel_humerusg.mdl";;
				#5) lstrSkelPartModel="models/props/debris/skeleton/cr_skel_humerusd.mdl";;
			esac
			
			#helpKeep spawnflags 257 FS_LongRangeView FS_SLEEP is mandatory or it wont work as land mine.
			#helpKeep none work, the skelleton parts are all too fragile and cant be dropped. #old: if health doesnt work, try "physdamagescale" "0.1"
			echo '
			"inertiaScale" "1.0"
			"fademindist" "-1"
			"fadescale" "1"
			"UseSpeedToCalculateSoundVolume" "1"
			
			"spawnflags"  "'"$(FUNCspawnFlags OBJ --nodefaults FSO_INTERACTIVE FSO_INITFROZEN)"'"
			"classname" "prop_physics"
			"model" "'"${lstrSkelPartModel}"'"
			"angles" "'"${lnRotationX}"' '"${lnRotationY}"' '"${lnRotationZ}"'"
			"health" "'"$(( $(FUNCpredictableRandom HP${nSkeletonPartCount}) % 33 + 7))"'"
			"physdamagescale" "'"0.$(( $(FUNCpredictableRandom PDS${nSkeletonPartCount}) % 8 + 1))"'"
			' >>"$lstrFlAddTmp"
#			"physdamagescale" "'"0.$(printf %02d $((RANDOM%98+1)))"'"
			
			# keep last as override!
			if((lnRandomSkelPart%10 < 5));then # theoretically half would explode (see FUNCprepareFireTrap too) but crc32 will make it actually happen randomly!
				FUNCexplosionData >>"$lstrFlAddTmp"
				#if [[ "$lstrSkelPartModel" == "models/props/debris/skeleton/cr_skel_thorax.mdl" ]];then
					## OnDamagedByPlayer OnDamaged
					#lstrAddEntityExtra+="$(FUNCprepareFireTrapBoxCollider "${lstrTargetName}_CastSpell")" #TODO this fails tho...
					#lstrAddEntityExtra+=
		#'
		#"modify:entity"
		#{
			#"TargetMarkers"
			#{
				#"targetname"	"'"${lstrTargetName}"'"
			#}
			#"add:key"
			#{
				#"OnBreak" "'"${lstrFireTrapTriggeredName}"',CastSpell,,0,-1,1,"
			#}
		#}
		#'
				#fi
			fi
			
			((nSkeletonPartCount++))&&:
			;;
		"gskSummonDevArrow")
			#lnYDisplacement=5
			echo '
			"combinability" "1"
			"combinetarget1enable" "1"
			"combinetarget2enable" "1"
			"combinetarget3enable" "1"
			"combinetarget4enable" "1"
			"combinetarget5enable" "1"
			"combinetarget6enable" "1"
			"combinetarget7enable" "1"
			"combinetarget8enable" "1"
			"combinetarget9enable" "1"
			"combinetarget10enable" "1"
			"UseSpeedToCalculateSoundVolume" "1"
			"physdamagescale" "0.1"
			"inertiaScale" "1.0"
			"fademindist" "-1"
			"fadescale" "1"
			
			"classname" "prop_ammo_arrow"
			"angles"      "'"${anTargetAngXYZ[x]} ${anTargetAngXYZ[y]} 90"'"
			"model" "models/items/weapons/quiver_guard/quiver_guard.mdl"
			"NbArrow" "3"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"
			' >>"$lstrFlAddTmp"
			;;
		"gskSummon_"*) #by luck I put all food beggining with '_' xD
			lnYDisplacement=5
			echo '
			"classname" "item_food_'"${lstrSummonCmd#gskSummon_}"'"
			"spawnflags"  "'"$(FUNCspawnFlags OBJ)"'"
			' >>"$lstrFlAddTmp"
			;;
		*)
			lbCommentOut=true
			echo '
			"targetname"   "'"${lstrTargetName}"'_TODO_FixMissingSupportFor_'"${lstrSummonCmd}"'"' >>"$lstrFlAddTmp"
			bWarnMissingSupport=true
			;;
	esac
	
	if $bIsNpc;then
		if $bSpawnNpcsAwake;then
			echo '
			"sleepstate" "0"' >>"$lstrFlAddTmp"
		fi
	fi
	
	if((lnYDisplacement!=0));then
		anTargetPosXYZ[z]="$(bc <<< " ${anTargetPosXYZ[z]} + (${lnYDisplacement}) ")"
		echo '
			"origin"      "'"${anTargetPosXYZ[x]} ${anTargetPosXYZ[y]} ${anTargetPosXYZ[z]}"'"' >>"$lstrFlAddTmp"
	fi
	
	if [[ -n "$lstrIgnore" ]];then
		echo '
			"targetname"  "IGNORED_'"${lstrIgnore}"'"' >>"$lstrFlAddTmp"
		lbCommentOut=true
	fi
	
	echo '
		}
' >>"$lstrFlAddTmp"
	
	if [[ -n "$lstrAddEntityExtra" ]];then
		echo "$lstrAddEntityExtra" >>"$lstrFlAddTmp"
	fi
	
	if $lbCommentOut;then
		cat "$lstrFlAddTmp" \
			|egrep -v "^$" \
			|sed -r -e 's@.*@//&@g' \
			>>"${strFlMapadds}"
	else # success
		cat "$lstrFlAddTmp" \
			|egrep -v "^$" \
			>>"${strFlMapadds}"
		if [[ -n "${strSpawnTriggerAtID}" ]];then
			astrTriggeredSpawnerTargetNameList+=("$lstrTargetName")
		fi
	fi
	
	rm "$lstrFlAddTmp"
}

if $bCreateSpawnsForCurrentMap;then
	if [[ -n "$lstrUseThisMap" ]];then # this comes from the specified params options like -M
		# rework using a (probably) carefully edited CLEAN file
		strFlCondump="$(FUNCmapCfg "${lstrUseThisMap}" "${lstrUseThisSector}").condump_CLEAN.txt"
	fi
	: ${strFlCondumpNewest:="$(ls -1tr "${strGameInstallMainFolder}/${strGameSubRelatFolderWriteAllHere}/condump"* |tail -n 1)"} #help
	: ${strFlCondump:="${strFlCondumpNewest}"} #help instead of being automatically the newest file, it can be the backup file like ex.: "gskmap_l02_b1-02_FrontYard_OK.cfg.condump.txt" or even the clean file ex.: "gskmap_l02_b1-02_FrontYard_OK.cfg.condump_CLEAN.txt"
	declare -p strFlCondump
	if ! ls -l "$strFlCondump";then
		FUNCechoInfo "[ERROR] condump file not found '$strFlCondump'"; 
		declare -p strFlCondumpNewest
		if FUNCaskYesNo "use newest condump to create a new one?";then
			strFlCondump="${strFlCondumpNewest}"
		else
			FUNCexit 1;
		fi
	fi
	
	while ! FUNCmapInfo "$strFlCondump";do FUNCwaitSeconds 3 "condump needs map info status data";done
	
	strMapCfgFile="$(FUNCmapCfg "${FUNCmapInfo_strMapName}" "${lstrUseThisSector}")"
	#if $bUpdateCondumpBkp || [[ ! -f "${strMapCfgFile}.condump.txt" ]];then
	if [[ -f "${strMapCfgFile}.condump.txt" ]];then
		cp -v "${strMapCfgFile}.condump.txt" "${strMapCfgFile}.condump.txt.$(FUNCdtFlNm).bkp"
	fi
	if ! cmp "$strFlCondump" "${strMapCfgFile}.condump.txt";then
		cp -vf "$strFlCondump" "${strMapCfgFile}.condump.txt"
	fi

	mkdir -vp "../mapadds/${FUNCmapInfo_strMapName}"
	strFlMapadds="../mapadds/${FUNCmapInfo_strMapName}/${strMapCfgFile}.AUTOGEN_MapAdds.txt"
	echo -n >"$strFlMapadds"
	echo '//AUTOGENERATED WITH '"$(basename "$0")"', DO NOT EDIT!!!
"mapadd_keyvalues"
{
	"PreInitialize"
	{	
' >>"$strFlMapadds"
	
	strFlExtractToSector=""
	if [[ -n "${lstrExtractSectorName}" ]];then
		strFlExtractToSector="${strMapCfgFile%.cfg}-${lstrExtractSectorName}.cfg.condump_CLEAN.txt"
		if [[ -f "$strFlExtractToSector" ]];then
			ls -l "$strFlExtractToSector"
			if ! FUNCaskYesNo "file already exists, continue?";then
				exit 0
			fi
		fi
		# but the remaining is not necessarily useful considering the 3D region determines the contents, so the original huge file suffices to extract all needed for that region!!!
		strFlExtractRemaining="${strMapCfgFile%.cfg}-ExtractRemaining.cfg.condump_CLEAN.txt"
		cp -v "${strFlExtractRemaining}" "${strFlExtractRemaining}.$(FUNCdtFlNm).bkp"&&:
		
		#trunc/init
		echo "$FUNCmapInfo_strMapStatus" >"${strFlExtractToSector}"
		echo "$FUNCmapInfo_strMapStatus" >>"${strFlExtractToSector}"
		echo "$FUNCmapInfo_strMapStatus" >"${strFlExtractRemaining}"
		echo "$FUNCmapInfo_strMapStatus" >>"${strFlExtractRemaining}"
		
		declare -gA aExtractXYZfrom="$(FUNCxyzArray --integer "$lstrExtractSectorFromXYZ")"
		declare -gA aExtractXYZto="$(  FUNCxyzArray --integer "$lstrExtractSectorToXYZ")"
		#echo "gskMapMessage RegionExtractedFrom ${aExtractXYZfrom[@]@K}" >>"$strFlExtractToSector"
		#echo "gskMapMessage RegionExtractedTo   ${aExtractXYZto[@]@K}"   >>"$strFlExtractToSector"
		echo "gskMapMessage RegionExtractedFromVector3D ${aExtractXYZfrom[x]} ${aExtractXYZfrom[y]} ${aExtractXYZfrom[z]}" >>"$strFlExtractToSector"
		echo "gskMapMessage RegionExtractedToVector3D ${aExtractXYZto[x]} ${aExtractXYZto[y]} ${aExtractXYZto[z]}"       >>"$strFlExtractToSector"
	fi
	
	# clean condump file is good for git
	strFlCondumpCleanNew="${strMapCfgFile}.condump_CLEAN.txt.NEW.txt"
	strFlCondumpClean="${strMapCfgFile}.condump_CLEAN.txt"
	if [[ "$strFlCondump" == "$strFlCondumpClean" ]];then
		strUseThisCondump="${strFlCondumpClean}.TMP.txt"
		cp -vf "$strFlCondumpClean" "${strUseThisCondump}"&&:
		strFlCondump="$strUseThisCondump"
	fi
	#if ! $bUsingCleanCondump;then
		#strMapMessages="$(egrep "(gskMapMessage|gskmsg)\ .*" "$strFlCondumpClean")"
		cp -vf "$strFlCondumpClean" "$strFlCondumpClean.$(FUNCdtFlNm).bkp"&&:
		echo "$FUNCmapInfo_strMapStatus" >"$strFlCondumpCleanNew" #trunc/init
		echo "$FUNCmapInfo_strMapStatus" >>"$strFlCondumpCleanNew"
		#echo "$strMapMessages" >>"$strFlCondumpCleanNew"
	#fi
	
	FUNCisInsideLine() { # <lFrom> <lTo> <lChk>
		local lFrom="$1";shift
		local lTo="$1";shift
		local lChk="$1";shift
		if((lFrom < lTo));then
			if((lChk > lFrom && lChk < lTo));then
				return 0
			fi
		else
			if((lChk > lTo && lChk < lFrom));then
				return 0
			fi
		fi
		return 1
	}
	FUNCisInsideExtractSector() {
		if ! FUNCisInsideLine "${aExtractXYZfrom[x]}" "${aExtractXYZto[x]}" "${anTargetPosXYZi[x]}";then return 1;fi
		if ! FUNCisInsideLine "${aExtractXYZfrom[y]}" "${aExtractXYZto[y]}" "${anTargetPosXYZi[y]}";then return 1;fi
		if ! FUNCisInsideLine "${aExtractXYZfrom[z]}" "${aExtractXYZto[z]}" "${anTargetPosXYZi[z]}";then return 1;fi
		return 0
		#if((anTargetPosXYZi[x] > aExtractXYZfrom[x])) && ((anTargetPosXYZi[x] < aExtractXYZto[x]));then
			#if((anTargetPosXYZi[y] > aExtractXYZfrom[y])) && ((anTargetPosXYZi[y] < aExtractXYZto[y]));then
				#if((anTargetPosXYZi[z] > aExtractXYZfrom[z])) && ((anTargetPosXYZi[z] < aExtractXYZto[z]));then
					#return 0
				#fi
			#fi
		#fi
		#return 1
	}
	FUNCprepareCleanDataExtractSector() {
		if [[ -z "$strFlExtractToSector" ]];then return 0;fi
		
		local j
		if FUNCisInsideExtractSector;then
			for((j=0;j<iTotEntryDataLines;j++));do
				echo "${astrAllLines[$((iLnDataIni+j))]}" >>"${strFlExtractToSector}"
			done
		else
			for((j=0;j<iTotEntryDataLines;j++));do
				echo "${astrAllLines[$((iLnDataIni+j))]}" >>"${strFlExtractRemaining}"
			done
		fi
	}
	FUNCprepareCleanDataOriginBkp() {
		#if $bUsingCleanCondump;then return 0;fi
		local j
		for((j=0;j<iTotEntryDataLines;j++));do
			local lstrLine="${astrAllLines[$((iLnDataIni+j))]}"
			#local lstrExtra=""
			if [[ "$lstrLine" =~ .*gskSpawnHint.* ]];then 
				#do not use, too confusing to give maintenance... lstrExtra="  // ( $((iSpawnCount+1))/${nTotSpawns} )";
				#lstrExtra="  // ( ${iSpawnCount}/${nTotSpawns} )";
				#
				echo "${strSpawnHintCore}  // ( ${iSpawnCount}/${nTotSpawns} )" >>"$strFlCondumpCleanNew"
			else
				echo "${lstrLine}" >>"$strFlCondumpCleanNew"
			fi
			#lstrLine="$(echo "${lstrLine}" |sed -r -e 's@(.*gskSpawnHint[^ ]*).*@\1@g')"
			#echo "${lstrLine}${lstrExtra}" >>"$strFlCondumpCleanNew"
		done
	}
	#bUsingCleanCondump=false;if [[ "$strFlCondump" == "$strFlCondumpClean" ]];then bUsingCleanCondump=true;fi
	#if ! $bUsingCleanCondump;then
		#cp -vf "$strFlCondumpClean" "$strFlCondumpClean.$(FUNCdtFlNm).bkp"&&:
		#echo "$FUNCmapInfo_strMapStatus" >"$strFlCondumpCleanNew"
		#echo "$FUNCmapInfo_strMapStatus" >>"$strFlCondumpCleanNew"
	#fi
	#FUNCprepareCleanDataOriginBkp() {
		#if $bUsingCleanCondump;then return 0;fi
		#for((j=0;j<iTotEntryDataLines;j++));do
			#local lstrLine="${astrAllLines[$((iLnDataIni+j))]}"
			#local lstrExtra="";if [[ "$lstrLine" =~ ^gskSpawnHint.* ]];then lstrExtra="  // ( $((iSpawnCount+1))/${nTotSpawns} )";fi
			#echo "${lstrLine}${lstrExtra}" >>"$strFlCondumpCleanNew"
		#done
	#}
	
	cp -v "$strMapCfgFile" "${strMapCfgFile}.$(FUNCdtFlNm).bkp"&&:
	FUNCtrash "$strMapCfgFile" # like a temp backup
	echo -n >"$strMapCfgFile"
	
	#strPosRestore="$(ugrep "${strRegexMapPos}" "$strFlCondump" |head -n 1 |sed -r -e "s@${strRegexMapPos}@\2@g" |tr -d 'xyz,\r')"
	#if [[ -z "$strPosRestore" ]];then
		#FUNCechoInfo "[ERROR:noPosToRestoreDetected]"
		#FUNCexit 1
	#fi
	#strRestorePosInTheEnd="setpos ${strPosRestore}"
	strRestorePosInTheEnd="setpos ${FUNCmapInfo_strPosRestore}"
	
	#mapfile -t astrSpawnHintList < <(egrep "gskSpawnHint" "$strFlCondump" -A 2 |egrep -v "\--" |tr -d '\r')
	mapfile -t astrAllLines < <(cat "$strFlCondump" |tr -d '\r')
	#for strSpawnHint in "${astrSpawnHintList[@]}";do
	: ${iMoreFoesSpawnIndexBegin:=0} #help change this to help append indexes in an existing map cfg file. also be careful with the `setpos` in the finishing last one. use like ex.: iMoreFoesSpawnIndexBegin=11 ./createNpcSpawnSwitches.sh -s temp;
	iSpawnCount=$iMoreFoesSpawnIndexBegin
	#iDataLines=4
	echo
#	echo "// FILL MAP WITH NPCs, total $((${#astrSpawnHintList[@]}/iDataLines))"
	nTotSpawns="$(cat "$strFlCondump" |grep "gskSpawnHint" -c)"
	if((nTotSpawns==0));then
		FUNCechoInfo "[ERROR:spawnSomeFoes] use F7 F8 keys"
		FUNCexit 1
	fi
	FUNCechoAndFillFile "// AUTO GENERATED WITH $(basename "$0"). DO NOT PATCH! Patch the '${strFlCondumpClean}' file instead!"
	FUNCechoAndFillFile "// FILL MAP WITH NPCs, total $nTotSpawns"
	#FUNCechoAndFillFile "alias gskCCnpcSpawn_helper \"\""
	strCmdsErasers="gskManaRegEraser; gskHMHurtmeEraser1of3; gskHMHurtmeEraser2of3; gskHMHurtmeEraser3of3; alias gskSmnWORK gskSmnWORKmoreFoes; alias gskSpawnHintDataErasable echo ErasedHintData" #erasers are  to avoid messing the player HP and Mana pools and remove effects that slowdown things like placing more foes at least
	#strCmdsON=" gskEchoOn; +duck; gskDevGodModeToggles; gskEffect100; ${strCmdsErasers}; alias gskWaitInteractDev gskWait333ms; " # do not use host_timescale 0.01 as it will mess teleporting. +duck is to help to fit yourself in smaller places causing less issues
	strCmdsON=" gskEchoOn; +duck; gskDevGodModeOn; gskEffect100; status;status; ${strCmdsErasers}; " # do not use host_timescale 0.01 as it will mess teleporting. +duck is to help to fit yourself in smaller places causing less issues. map data is to help on recreating the file with new lines of data later
	strCmdsOFF=" -duck; gskDevGodModeOff; gskEffectOFF; gskEchoOff; +gskReloadCfgs " # +gskReloadCfgs is to restore what was erased
	FUNCechoAndFillFile "alias +gskCCnpcSpawn_next \"${strCmdsON}; +gskCCnpcSpawn_$( printf %03d $((iSpawnCount)) )\"" # initializes with some dev toggles
	FUNCechoAndFillFile "alias gskSndSpawned \"play arkane/fix_inter/book_close.wav\""
	#for((i=0;i<${#astrSpawnHintList[@]};i+=iDataLines));do
	astrFinalMessages=()
	strFinalMessages=""
	
	#help @InfoID="Map final messages" put this on the condump ex.: gskMapMessage Your message...
	mapfile -t astrFinalMessages < <(egrep "(gskMapMessage|gskmsg)\ .*" "$strFlCondump" |tr '"' "'" |sed -r -e 's@.*(gskMapMessage|gskmsg) (.*)@\2@g')
	for((iMsg=0;iMsg<${#astrFinalMessages[@]};iMsg++));do
		if ! FUNCvalidateConsoleEchoMsg "${astrFinalMessages[$iMsg]}";then
			FUNCexit 1
		fi
		strFinalMessages+="echo ${astrFinalMessages[$iMsg]}; "
		echo "gskMapMessage ${astrFinalMessages[$iMsg]}" >>"$strFlCondumpCleanNew"
	done
	
	#help @InfoID="Use existing spawn trigger" put this on the condump ex. for L02_B1: gskSpawnTriggerID tim_spwaner (then in the line below put this ex.: gskSpawnTriggerBeginIndex 2) #TODO may be seek other mods for mapadd files looking for last Template[0-9]* to start from, also look at .vmf file but not everyone may have the hammer sdk installed...
	#strSpawnTriggerLine=""
	#if egrep "^gskSpawnTriggerID.*On" "$strFlCondump";then
		#strSpawnTriggerLine="$(egrep "^gskSpawnTriggerID.*On" "$strFlCondump" |tail -n 1)"
		##strSpawnTriggerAtID="$(      egrep "^gskSpawnTriggerID"         "$strFlCondump" |awk '{print $2}')"
		##nSpawnTriggerTemplateBeginIndex="$(egrep "gskSpawnTriggerBeginIndex" "$strFlCondump" |awk '{print $2}')"
		##echo "gskSpawnTriggerBeginIndex $nSpawnTriggerTemplateBeginIndex" >>"$strFlCondumpCleanNew"
		
		##echo "${strSpawnTriggerLine}" >>"$strFlCondumpCleanNew"
		
		#lstrSTRegex="^gskSpawnTriggerID\s*([0-9]*)\s*([a-zA-Z0-9_-]*)\s*[^,]*(.*)"
		#llstrLogicRelayID="$(         echo "$strSpawnTriggerLine" |tr -d '"\r' |sed -r -e "s@${lstrSTRegex}@\1@g")"
		#llstrLogicRelayOnTrigger="$(  echo "$strSpawnTriggerLine" |tr -d '"\r' |sed -r -e "s@${lstrSTRegex}@\2@g")"
		#llstrLogicRelaySpawnParams="$(echo "$strSpawnTriggerLine" |tr -d '"\r' |sed -r -e "s@${lstrSTRegex}@\3@g")" #ignored
		#echo "gskSpawnTriggerID ${llstrLogicRelayID}" >>"$strFlCondumpCleanNew"
		#echo "gskSpawnTriggerType ${llstrLogicRelayOnTrigger}" >>"$strFlCondumpCleanNew"
	#fi
	#if egrep "^gskSpawnNoBurrowAllowed" "$strFlCondump";then
		#echo "gskSpawnNoBurrowAllowed" >>"$strFlCondumpCleanNew"
		#bAllowBurrow=false
	#fi
	#if egrep "^gskSpawnMode" "$strFlCondump";then #gskSpawnMode TrapFall
		#egrep "^gskSpawnMode" "$strFlCondump" >>"$strFlCondumpCleanNew"
		#strSpawnMode="$(egrep "^gskSpawnMode" "$strFlCondump" |awk '{print $2}')"
	#fi
	function FUNCgskOptions() {
		local lbArray=false;if [[ "$1" == --array ]];then shift;lbArray=true;fi
		local lnAllowManyIndex=1;if [[ "$1" == --allowmany ]];then shift;lnAllowManyIndex=$1;shift;fi #help <1...> line number
		local lstrOpt="$1";shift
		local lstrOptDefaultValue="$1";shift
		local lstrData="$(egrep "^${lstrOpt}\s" "${strFlCondump}" |egrep -v ForceSpawn |tail -n $lnAllowManyIndex |head -n 1)"&&: #TODO explain ForceSpawn
		if [[ -n "$lstrData" ]];then
			FUNCechoInfo "lstrData='$lstrData' lstrOpt='$lstrOpt' lstrOptDefaultValue='$lstrOptDefaultValue'" #declare -p lstrData >&2
			echo "$lstrData" >>"$strFlCondumpCleanNew"
			if $lbArray;then
				echo "$lstrData" |sed -r -e "s@${lstrOpt}\s*(.*)@\1@g" #OUTPUT custom value array, expected: ID Values...
			else
				echo "$lstrData" |awk '{print $2}' #OUTPUT custom value with auto trimmed spaces
			fi
		else
			echo "$lstrOptDefaultValue" #OUTPUT
		fi
		return 0
	}
	strSpawnTriggerAtID="$(FUNCgskOptions "gskSpawnTriggerAtID" "")"
	strSpawnPlayerInputsTargetName="$(FUNCgskOptions "gskSpawnPlayerInputsTargetName" "")"
	#if [[ -n "$strSpawnTriggerAtID" ]];then
		#echo "gskSpawnTriggerAtID ${strSpawnTriggerAtID}" >>"$strFlCondumpCleanNew"
	#fi
	strSpawnTriggerType="$(FUNCgskOptions "gskSpawnTriggerType" "")" #help
	fSpawnDelayInitial="$(FUNCgskOptions "gskSpawnDelayInital" 0.0)" #help
	fSpawnDelayIncrement="$(FUNCgskOptions "gskSpawnDelay" 0.0)" #help 0.05 unfortunately this delay doesnt make the spawn of NPCs happen smoothly, it will just lag a bit many times... the only good thing is to prevent their physics boxes colliding if they are placed initially too close  to each other. Tho this is great for falling static objects like gskSummonDevTrapFireCeiling
	bSpawnNpcsAwake="$(FUNCgskOptions "gskSpawnNpcsAwake" false)" #help
	bAllowBurrow="$(FUNCgskOptions "gskSpawnBurrowAllowed" true)" #help you can override and force re-prepare all mapadds with them all not hidden
	iSpawnMaxRespawns="$(FUNCgskOptions "gskSpawnMaxRespawns" 1)" #help 
	
	nNpcFlagsNpcTot=$(egrep "gskSpawnNpcFlags" "${strFlCondump}" -c)&&:
	for((nNpcFlagsIndex=1;nNpcFlagsIndex<=nNpcFlagsNpcTot;nNpcFlagsIndex++));do
		strSpawnNpcFlagsTmp="$(FUNCgskOptions --array --allowmany $nNpcFlagsIndex "gskSpawnNpcFlags" "")"
		strSpawnNpcFlagsID="$(echo "$strSpawnNpcFlagsTmp" |awk '{print $1}')"
		astrSpawnNpcFlags[${strSpawnNpcFlagsID}]="$(echo "$strSpawnNpcFlagsTmp" |sed -r -e "s@.*${strSpawnNpcFlagsID}\s*(.*)@\1@g")"
		if [[ -z "$strSpawnNpcFlagsTmp" ]];then break;fi
	done
	
	declare -p strFlCondump strFlCondumpClean strFlCondumpCleanNew strSpawnTriggerAtID strSpawnTriggerType fSpawnDelayInitial fSpawnDelayIncrement bSpawnNpcsAwake bAllowBurrow nNpcFlagsNpcTot astrSpawnNpcFlags >&2
	#if egrep "^gskSpawnDelay" "$strFlCondump";then
		#egrep "^gskSpawnDelay" "$strFlCondump" >>"$strFlCondumpCleanNew"
		#fSpawnDelayIncrement="$(egrep "^gskSpawnDelay" "$strFlCondump" |awk '{print $2}')"
	#fi
	#if egrep "^gskSpawnNpcsAwake" "$strFlCondump";then
		#egrep "^gskSpawnNpcsAwake" "$strFlCondump" >>"$strFlCondumpCleanNew"
		#bSpawnNpcsAwake="$(egrep "^gskSpawnNpcsAwake" "$strFlCondump" |awk '{print $2}')"
	#fi
	
	#: ${bCollectTargetPos:=true} #help temporary to update with old files
	bCollectTargetPos=true
	if ! egrep -q "prop at .* missing modelname" "$strFlCondump";then bCollectTargetPos=false;fi
	if ! $bCollectTargetPos;then ((iTotEntryDataLines-=2))&&:;fi
	
	if egrep -nH "(setpos.*setpos|setang.*setang|prop at.*prop at|missing modelname.*missing modelname)" "$strFlCondump";then FUNCexit 1 "fix it at CLEAN file (not TMP) and re-run the script";fi
	
	for((i=0;i<${#astrAllLines[@]};i++));do
		#set -x
		strMODE=SpawnNPC
		strLine="${astrAllLines[$i]}"
		if [[ "$strLine" =~ .*gskSpawnHint.* ]];then # this matches gskSpawnHint_gskSpawnHint_gskSpawnHint even if one or 2 letters is missing
			strCount="$(     printf %03d $((iSpawnCount  )) )"
			strCountShow="$( printf   %d $((iSpawnCount  )) )" # this complicates/confuses fixing the clean file... strCountShow="$( printf   %d $((iSpawnCount+1)) )" # begins in 1 and ends like 45/45 looks better but is messed up
			strCountNext="$( printf %03d $((iSpawnCount+1)) )"
			
			#if [[ "$strLine" =~ ^gskSpawnHint_DropPotion.* ]];then
				#iTotEntryDataLines=3
				#if [[ "$strLine" =~ ^gskSpawnHint_DropPotionLife.* ]];then
					#strMODE=DropItem
					#strDropItem="gskMapDevDropPotionLife"
				#fi
				#if [[ "$strLine" =~ ^gskSpawnHint_DropPotionMana.* ]];then
					#strDropItem="gskMapDevDropPotionMana"
				#fi
			#fi
			
			iLnDataIni=$i
			iLnData=$iLnDataIni;#declare -p iLnData
			
			FUNCprepareCleanDataOriginBkp
			
			function FUNCeditCondumpAtLn() {
				FUNCechoInfo "[ERROR:invalidPOS] ( the engine sometimes do not print some letters!!! :O ), FailFixBiggestLineConflictFor: $1"
				#"$strExecEdit" "$strFlCondump:$((iLnData+1))"
				set -x;"$strExecEdit" "${strFlCondumpClean}:$((iLnData+1))" "${strFlCondump}:$((iLnData+1))";set +x
				FUNCexit 1 "you need to re-run the script"
			}
			
			if $bCollectTargetPos;then
				((iLnData++))&&:;strTargetPos="${astrAllLines[$iLnData]}"
				((iLnData++))&&:;strTargetPosChk="${astrAllLines[$iLnData]}" #as engine may not print one char! :O
				if ! strTargetPos="$(FUNCreturnBiggestLinePipe "$strTargetPos" "$strTargetPosChk")";then FUNCeditCondumpAtLn "TargetPos";fi
				if ! egrep -q "^prop at " <(echo "$strTargetPos");then FUNCeditCondumpAtLn "TargetPos2";fi
				if egrep -q "(prop at.*prop at|missing modelname.*missing modelname)" <(echo "$strTargetPos");then FUNCeditCondumpAtLn "TargetPos3";fi
			fi
			
			((iLnData++))&&:;strSelfPosAngleCmd="${astrAllLines[$iLnData]}"
			((iLnData++))&&:;strSelfPosAngleCmdChk="${astrAllLines[$iLnData]}" #as engine may not print one char! :O
			if ! strSelfPosAngleCmd="$(FUNCreturnBiggestLinePipe "$strSelfPosAngleCmd" "$strSelfPosAngleCmdChk")";then FUNCeditCondumpAtLn "SelfPosAngle";fi
			if ! egrep -q "^setpos " <(echo "$strSelfPosAngleCmd");then FUNCeditCondumpAtLn "SelfPosAngle2";fi
			if egrep -q "(setpos.*setpos|setang.*setang)" <(echo "$strSelfPosAngleCmd");then FUNCeditCondumpAtLn "SelfPosAngle3";fi
			strSelfPosAngleCmd="$(FUNCposAngAsCmd "$strSelfPosAngleCmd")"
			strSelfPosAngleCmdFixed="$(FUNCfixPosAng "${strSelfPosAngleCmd}")"

			bInteractUseMode=false
			strAliasValue=""
			strAliasValue+="alias gskPosR $(echo "${strSelfPosAngleCmdFixed}" |sed -r -e 's@(.*);(.*)@\1@g'); "
			strAliasValue+="alias gskAngR $(echo "${strSelfPosAngleCmdFixed}" |sed -r -e 's@(.*);(.*)@\2@g'); "
			strAliasValue+="gskPosR;gskAngR;gskWait333ms; gskPosR;gskAngR;gskWait333ms; gskPosR;gskAngR;gskWait333ms; " # it is repeated a few times with a small delay because the engine does not teleport the player, it interpolates like a super fast fly!!! right? also, if there is acceleration before teleporting, that acceleration remains after teleporting causing a displacement right?
			strAliasValueLift=""
			strAliasInfo=""
			strAliasInfo+="echo Spawning:${strCountShow}/${nTotSpawns} >>> $( crc32 <(echo "$(FUNCposAngAsCmd "$strSelfPosAngleCmd" |tr -d ' ')") ) <<<; " #help @InfoID="DetectMissingSpawnings" grep "DetectMissingSpawnings" thisScript.sh
			#help DetectMissingSpawnings how to use ex.: colordiff <(egrep ">>> [^ ]* <<<" -io "gskmap_L00.cfg"|sort) <(egrep ">>> [^ ]* <<<" -io "gskmap_L00-01_NewToReplace.cfg"|sort) #where 01_NewToReplace was generated from a new fresh condump
			strAliasInfo+="echo PosAng Asked=[$(FUNCposAngAsEchoShort "$strSelfPosAngleCmd")]; " # asked when creting while flying as god and from that condump
			strAliasInfo+="echo PosAng Fixed=[$(FUNCposAngAsEchoShort "$strSelfPosAngleCmdFixed")]; " # expectedly fixed because the engine has that discrepance when restoring pos/ang
			bSetName=true
			case "$strMODE" in
				SpawnNPC)
					((iLnData++))&&:;strSpawnCommand="$(    echo "${astrAllLines[$iLnData]}" |awk '{print $1}')"
					((iLnData++))&&:;strSpawnCommandChk="$( echo "${astrAllLines[$iLnData]}" |awk '{print $1}')"
					if ! strSpawnCommand="$(FUNCreturnBiggestLinePipe "$strSpawnCommand" "$strSpawnCommandChk")";then FUNCeditCondumpAtLn "SpawnCommand";fi
					#if [[ "$strNPC" != "$strNPCchk" ]];then
						#if $bAutoFixMissingChars;then
							#if((${#strNPCchk} > ${#strNPC}));then
								#strNPC="$strNPCchk"
							#fi
						#fi
					#fi
					
					if [[ "$strSpawnCommand" == "+gskInteractUseMoreFoes" ]];then
						bSetName=false;
						#strAliasValue+="mm_host_timescale 10; gskWait333ms; "
					elif [[ "$strSpawnCommand" =~ ^dummy.* ]];then #help it usually comes with a hint like dummyJustTeleportHere
						bSetName=false;
					elif [[ "$strSpawnCommand" == "gskSkillPointAdd" ]];then
						bSetName=false;
					else
						FUNCvalidateNPC "$strSpawnCommand" "$strFlCondump" "$iLnData"
					fi
					#strAliasInfo+=":${strSpawnCommand#mm_npc_create_}; "
					strAliasValue+="${strAliasInfo}; "
					: ${bDumpCurrentPosAng:=false} #help dumping the existing configured pos/ang is much more consistent as the game engine provides modified pos/ang after setpos setang when you getpos :(
					if $bDumpCurrentPosAng;then
						strAliasValue+="gskSpawnHintData; "
					else
						strPosAngEcho="echo $(FUNCposAngAsEcho "$strSelfPosAngleCmd")" #must be the collected from clean dump file (not the fixed pos/ang)
						FUNCchkSpawnHintData \
						               "echo gskSpawnHint; gskTargetPos;gskTargetPos; getpos;getpos; " #DO NOT EDIT THIS PARAM, IT MUST BE IN SYNC!
						strAliasValue+="echo gskSpawnHint; gskTargetPos;gskTargetPos; ${strPosAngEcho};${strPosAngEcho}; "
					fi
					# Keep strSpawnCommand as last important detected line of command data (anything after it may deprecate or be temporary).
					strAliasValue+="echo ${strSpawnCommand};echo ${strSpawnCommand}; ${strSpawnCommand}; getpos;getpos; gskSndSpawned; echo FinishedSpawning:${strCountShow} <<<>>>; " # it is important to wait a bit after the real command otherwise it may teleport and execute 2 or more commands elsewhere. TODO getpos here is to compare with the original and try to provide a better restore positioning one day. It is after the last important line strSpawnCommand but may be reused automatically temporarily.
					;;
				#InteractUse)
					#strAliasValue+="+use; ${strAliasInfo}:${strDropItem#gskMapDevDrop}; "
					#;;
				#DropItem) #help @Info ID="DroppingItems" prefer to place these at the end of the file to not mess NPCs placement
					#strAliasValue+="${strDropItem}; ${strAliasInfo}:${strDropItem#gskMapDevDrop}; "
					#;;
			esac
			strAliasValue+="alias +gskCCnpcSpawn_next +gskCCnpcSpawn_${strCountNext}; alias -gskCCnpcSpawn_next -gskCCnpcSpawn_${strCountNext}; "
			#FUNCechoAndFillFile "alias +gskCCnpcSpawn_${strCount} \"-gskInteractUseDev; ${strAliasValue}\"" #-gskInteractUseDev is to grant next +gskInteractUseDev wont break.
			FUNCechoAndFillFile "alias +gskCCnpcSpawn_${strCount} \"${strAliasValue}\""
			#if $bInteractUseMode;then
				#FUNCechoAndFillFile "alias -gskCCnpcSpawn_${strCount} \"+gskInteractUseDev\"" #the action must happen after the teleport
			#else
			if $bSetName;then
				FUNCechoAndFillFile "alias -gskCCnpcSpawn_${strCount} \"ent_setname $(FUNCentityName); ${strAliasValueLift}; \""
			else
				FUNCechoAndFillFile "alias -gskCCnpcSpawn_${strCount} \"\""
			fi
			
			if $bCollectTargetPos;then
				declare -gA anTargetPosXYZ="$(FUNCxyzArray "$(echo "$strTargetPos" |sed -r -e 's@.*prop at (.*) missing modelname.*@\1@g')")"
				declare -gA anTargetAngXYZ="$(FUNCxyzArray --integer "$(echo "$strSelfPosAngleCmd" |tr -d '\r' |sed -r -e 's@.*setang (.*)@\1@g')")"
				FUNCmapadds "$strSpawnCommand"
				
				declare -gA anTargetPosXYZi="$(FUNCxyzArray --integer "$(echo "$strTargetPos" |sed -r -e 's@.*prop at (.*) missing modelname.*@\1@g')")"
				FUNCprepareCleanDataExtractSector
			fi
			
			echo "${strCountShow}/${nTotSpawns}: $strSpawnCommand" #progress
			
			((iSpawnCount++))&&:
			
			if(( iTotEntryDataLines != (iLnData - iLnDataIni + 1) ));then
				FUNCechoInfo "[ERROR:DEV] invalid iTotEntryDataLines=$iTotEntryDataLines iLnData=$iLnData iLnDataIni=$iLnDataIni"
				exit 1
			fi
			i=$iLnData # jump skip, next loop will be +1
		fi
	done
	
	FUNCappendToSpawnTrigger
	echo '
	}
}
' >>"$strFlMapadds"
	
	#FUNCechoAndFillFile "alias +gskCCnpcSpawn_${strCountNext} \"echo FinishedSpawnings; gskSndDONE; ${strRestorePosInTheEnd}; ${strCmdsOFF}; -gskInteractUseDev; alias gskCCnpcSpawn_next +gskCCnpcSpawn_Finished; \"" #this also prevents continuing thru some previous list entries of a previous test run or map may be. -gskInteractUseDev is to grant next +gskInteractUseDev wont break.
	FUNCechoAndFillFile "alias +gskCCnpcSpawn_${strCountNext} \"echo FinishedSpawnings; gskSndDONE; ${strRestorePosInTheEnd}; ${strCmdsOFF}; alias +gskCCnpcSpawn_next +gskCCnpcSpawn_Finished; alias -gskCCnpcSpawn_next -gskCCnpcSpawn_Finished; save gskFinishedSpawnings_${FUNCmapInfo_strMapName}; condump; pause; \"" # using finish alias also prevents continuing thru some previous list entries of a previous test run or map may be.
	FUNCechoAndFillFile "alias -gskCCnpcSpawn_${strCountNext} \"\""
	FUNCechoAndFillFile "alias +gskCCnpcSpawn_Finished \"gskEchoOn; ${strFinalMessages}; echo Finished Spawnings Already for this map $FUNCmapInfo_strMapName\""
	FUNCechoAndFillFile "alias -gskCCnpcSpawn_Finished \"gskEchoOff\""
	FUNCechoAndFillFile "clear" # before beggining each spawning, this is good
	FUNCechoAndFillFile "echo \"DO THESE NOW PLEASE!!! (super important to avoid toggles getting unsynchronized)\""
	FUNCechoAndFillFile "echo \"All below is to confirm you are in a normal gameplay mode, (each command you can double click, Ctrl+C, TAB, Ctrl+V, and run 1 or 2 times to be sure they are correct ). So you need to be sure:\""
	FUNCechoAndFillFile "echo \"                                    COMMAND\""
	FUNCechoAndFillFile "echo \" Be sure You are standing:          -duck\""
	FUNCechoAndFillFile "echo \" Be sure You cannot fly (OFF):      NoClip\""
	FUNCechoAndFillFile "echo \" Be sure Foes can detect you (OFF): NoTarget\""
	FUNCechoAndFillFile "echo \" Be sure AI is (Enabled):           AI_Disable\""
	FUNCechoAndFillFile "echo \" Be sure You are not immune (OFF):  Buddha\""
	FUNCechoAndFillFile "echo \"A simple way is:\""
	FUNCechoAndFillFile "echo \" - Stand up (as will auto crouch to help fit and positioning).\""
	FUNCechoAndFillFile "echo \" - Close the console. While you can bind +gskCCnpcSpawn_next to a key like F4 (that will work with the console opened), it will not work when releasing the key to execute -gskCCnpcSpawn_next.\""
	FUNCechoAndFillFile "echo \" - Hide your weapon (optional).\""
	FUNCechoAndFillFile "echo \"Now, repeatedly press the key to spawn the next NPC: +gskCCnpcSpawn_next, but WAIT for the finished spawn sound or it will BUG(spawns 2 or more in a single location)!!!\""
	FUNCechoAndFillFile "echo \"You will be in developer mode and carefully teleported to the location and rotation required for the spawning and without triggering anything.\""
	FUNCechoAndFillFile "echo \"Obs.: your vision is blurred to the spawn and location be a surprise.\"" #TODO fadeout to completely hide spawnings? will make it impossible to detect issues tho.
	
	if egrep "^Unknown command: rm[0-9]*" -i "${strMapCfgFile}.condump.txt";then #help just type rm1 rm3 etc, will not be recognized as a command but will be logged!
		FUNCechoInfo "[WARN] removes detected, better edit to remove from that line up to 'gskSpawnHint' and rerun!" #TODO this can be scripted easily if the echo on the console is like: RemoveAbove=1 or Remove=1 or RM1; echo RM1; echo rm2
		echo "${strExecEdit} '${strMapCfgFile}.condump.txt'"
		echo "strFlCondump='${strMapCfgFile}.condump.txt' $0 ${astrAllParams[@]}"
		FUNCwait10s "continue"
	fi
	
	if egrep "TODO" "$strFlMapadds";then
		ls -l "$strFlMapadds"
		FUNCwait10s "There are not supported spawnings or other TODOs at mapadds file."
	fi
	
	touch -r "$strFlCondumpClean" "$strFlCondumpCleanNew"&&:
	cat "$strFlCondumpCleanNew" |sed -r -e 's@([^ \t]*)\s*$@\1@g' >"$strFlCondumpClean" #after all went well, also trim trailing spaces
	touch -r "$strFlCondumpCleanNew" "$strFlCondumpClean"
	ls -l "$strMapCfgFile"
	
	if $bWarnMissingSupport;then
		FUNCsay "warning: Some summoning support is missing."
	fi
	if $bWarnPlayerInputsNmNotSet;then
		FUNCsay "warning: required player inputs target name not set"
	fi
fi

if $bCreateSummonList;then # create spawner aliases
	strAliasMode=""
	case "$strSpawnerMode" in
		MoreFoes)
			if ! FUNCaskYesNo "Do not use, prefer only the Summoning list. Continue anyway? Will be deprecated soon.";then exit;fi
			astrNPC=("${astrNPCmoreFoes[@]}")
			strAliasMode="CCnpc" #CreateChaos NPCs
			;;
		Summoning)
			#astrNPC=("${!astrNPCsummonings_Cost[@]}")
			astrNPC=("${astrNPCsummon_ID[@]}")
			strAliasMode="GPSmn" #GamePlay Summoning
			;;
		*) echo "invalid strSpawnerMode='$strSpawnerMode'"; exit 1;;
	esac
	
	echo >gskSummonList.cfg #trunc/init
	echo "// Total ${#astrNPC[@]} NPCs/Items" |tee -a "gskSummonList.cfg"
	echo |tee -a "gskSummonList.cfg"
	echo "alias +pauseSummonCycle \"pause;\" //to disable pausing, erase the alias like: alias +pauseSummonCycle" |tee -a "gskSummonList.cfg"
	echo "alias -pauseSummonCycle \"pause;\" //to disable pausing, erase the alias like: alias -pauseSummonCycle" |tee -a "gskSummonList.cfg"
	echo |tee -a "gskSummonList.cfg"
	echo "alias mm_npc_create_facehugger \"mm_npc_create npc_facehugger models/NPC/Facehugger/Npc_Facehugger.mdl\"" |tee -a "gskSummonList.cfg"
	echo |tee -a "gskSummonList.cfg"
	
	# these could work but the engine do not allow it. The NPC is created but the special item (bread or potion) is badly positioned at feet and on death it just vanishes.
	#  mm_npc_create npc_necro_guard_bow models/npc/Necroguard/npc_necroguard.mdl item_food_bread01_cooked weapon_arx_short_sword  weapon_arxcrossbow
	#  mm_npc_create npc_necro_guard_bow models/npc/Necroguard/npc_necroguard.mdl item_potion_life weapon_arx_short_sword weapon_arxcrossbow
	#  mm_npc_create npc_necro_guard models/npc/Necroguard/npc_necroguard.mdl item_potion_life item_potion_life weapon_arx_short_sword weapon_mm_shield_necroguard
	
	for((i=0;i<${#astrNPC[@]};i++));do
		strSpawnCommand="${astrNPC[$i]}"
		iNext=$((i+1))&&:
		if(( i == (${#astrNPC[@]}-1) ));then
			iNext=0
		fi
		case "$strSpawnerMode" in
			MoreFoes)
				strShortName="${strSpawnCommand#mm_npc_create_}"
				;;
			Summoning)
				strShortName="[${astrNPCsummon_Type[$i]}] $(echo "${strSpawnCommand}" |sed -r -e 's@[+]*gskSummon(.*)@\1@g') HP${astrNPCsummon_Cost[${i}]}"
				;;
			*) echo "invalid strSpawnerMode='$strSpawnerMode'" >&2; exit 1;;
		esac
		FUNCaliasNpcSpawner "${i}" "${strAliasMode}" "${strShortName}" "${#astrNPC[@]}" |tee -a "gskSummonList.cfg"
	done
	echo
	echo "// NOW COPY THE ABOVE INTO SOME CONFIG FILE (but is already at gskSummonList.cfg)"

	if $bOldSummonCacheLoaded && ls -l "$strFlDBsummoningsTmp";then
		if FUNCaskYesNo "used old summon cache, trash it? helps on refreshing with new or changed gskSummon... commands.";then
			FUNCtrash "$strFlDBsummoningsTmp"
			echo ">>>>>>>>>>>>>>>>>>>>>>>> NOW RE-RUN IT <<<<<<<<<<<<<<<<<<<<<<<<<<<<"
			echo ">>>>>>>>>>>>>>>>>>>>>>>> NOW RE-RUN IT <<<<<<<<<<<<<<<<<<<<<<<<<<<<"
			echo ">>>>>>>>>>>>>>>>>>>>>>>> NOW RE-RUN IT <<<<<<<<<<<<<<<<<<<<<<<<<<<<"
		fi
	fi
fi

: ${bRefreshMount:=true}
if $bRefreshMount;then
	FUNCrefreshMount
fi
