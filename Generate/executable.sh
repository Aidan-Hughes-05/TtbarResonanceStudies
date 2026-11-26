#!/bin/bash
# Setup the necessary ATLAS environment.
source ${ATLAS_LOCAL_ROOT_BASE}/user/atlasLocalSetup.sh

# Arguments: the first argument is the random seed, the second argument is the job option file.
PROCESS=${1} # This is the random seed for MadGraph.
OUTPUT_DIR_NAME=${2} # This is the name of the output directory to store results.
JOBOPTION=${3} # This is the job option file to use.
COUPLING=${4} # This is the coupling value to set in the job option file.
MASS=${5} # This is the mass value to set in the job option file.
LEVEL=${6} # This is the level to set in the job option file.
DECAY=${7} # This is the decay mode to set in the job option file.
echo "TtbarEventGeneration::INFO: Job started with PROCESS=${PROCESS}, JOBOPTION=${JOBOPTION}, COUPLING=${COUPLING}, MASS=${MASS}, LEVEL=${LEVEL}, DECAY=${DECAY}"

BASE_PATH=/home/hughesa/dip_hunting/TtbarResonanceStudies
OUTPUT_DATADIR=/home/hughesa/dip_hunting/MadGraphOutputs/Test24_11

DELPHES_CARD_NAME=delphes_card_ATLAS.tcl
DELPHES_CARD_PATH=${BASE_PATH}/MG5_aMC_v3_5_11/Delphes/cards/${DELPHES_CARD_NAME}

PYTHIA_CARD_PATH=${BASE_PATH}/MG5_aMC_v3_5_11/custom_pythia_cards/pythia8_card_allhad.dat

mkdir -p ${OUTPUT_DATADIR} # create the output directory if it doesn't exist
echo "TtbarEventGeneration::INFO: Output data directory is ${OUTPUT_DATADIR}"
echo "TtbarEventGeneration::INFO: Source code base path is ${BASE_PATH}"

STEERINGFILE=${BASE_PATH}/Generate/JobOptions/${JOBOPTION}
# create a new steering file for each random seed
NEW_STEERINGFILE=${JOBOPTION}${PROCESS}_CE${COUPLING}_M${MASS}
echo "TtbarEventGeneration::INFO: Making steering file replacements in ${NEW_STEERINGFILE}"
sed "s|REPLACESEED|${PROCESS}|g" ${STEERINGFILE} > ${NEW_STEERINGFILE}
sed -i "s|REPLACEOUTPUT|output${PROCESS}|g" ${NEW_STEERINGFILE}
sed -i "s|REPLACE_COUPLING|${COUPLING}|g" ${NEW_STEERINGFILE}
sed -i "s|REPLACE_MASS|${MASS}|g" ${NEW_STEERINGFILE}

# Set the shower and detector arguments based on the inputted simulation level argument.
if [ "${LEVEL}" = "0" ]; then
    sed -i "s|REPLACE_SHOWER|OFF|g" ${NEW_STEERINGFILE}
    sed -i "s|REPLACE_DETECTOR|OFF|g" ${NEW_STEERINGFILE}
    sed -i "s|REPLACE_DELPHES_CARD| |g" ${NEW_STEERINGFILE}
elif [ "${LEVEL}" = "1" ]; then
    sed -i "s|REPLACE_SHOWER|Pythia8|g" ${NEW_STEERINGFILE}
    sed -i "s|REPLACE_DETECTOR|Delphes|g" ${NEW_STEERINGFILE}
    sed -i "s|REPLACE_DELPHES_CARD|${DELPHES_CARD_PATH}|g" ${NEW_STEERINGFILE}
else
    echo "TtbarEventGeneration::ERROR: Invalid simulation level value: ${LEVEL}. Must be 0 for parton level or 1 for detector level."
    exit 1
fi
# Set decay path based on the inputted decay argument.
if [ "${DECAY}" = "0" ]; then
    sed -i "s|REPLACE_PYTHIA_CARD| |g" ${NEW_STEERINGFILE}
elif [ "${DECAY}" = "1" ]; then
    sed -i "s|REPLACE_PYTHIA_CARD|${PYTHIA_CARD_PATH}|g" ${NEW_STEERINGFILE}
else
    echo "TtbarEventGeneration::ERROR: Invalid decay mode value: ${DECAY}. Must be 0 for all paths/no decay (with/without pythia8), 1 for all-hadronic"
    exit 1
fi
# Run MadGraph and copy the custom helas routines
echo "TtbarEventGeneration::INFO: Running MadGraph and copying custom HELAS routines."
cp -r ${BASE_PATH}/Custom_HELAS/ .
${BASE_PATH}/MG5_aMC_v3_5_11/bin/mg5_aMC -f ${NEW_STEERINGFILE}

# Move the results and steering file to the output directory.
echo "TtbarEventGeneration::INFO: MadGraph finished. Copying output files."

if [ "${LEVEL}" = "0" ]; then
    mkdir ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}
    mv output${PROCESS}/Events/run_01/unweighted_events.lhe.gz ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/unweighted_events_${PROCESS}.lhe.gz
    gunzip -f ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/unweighted_events_${PROCESS}.lhe.gz
    mv ${NEW_STEERINGFILE} ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/steering${PROCESS}
else  
    mkdir ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME} 
    mv output${PROCESS}/Events/run_01/unweighted_events.lhe.gz ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/unweighted_events_${PROCESS}.lhe.gz
    mv output${PROCESS}/Events/run_01/tag_1_delphes_events.root ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/${OUTPUT_DIR_NAME}_${PROCESS}.root
    mv output${PROCESS}/Events/run_01/*.hepmc.gz ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/${OUTPUT_DIR_NAME}_${PROCESS}.hepmc.gz
    mv output${PROCESS}/Events/run_01/*pythia*.log ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/${OUTPUT_DIR_NAME}_${PROCESS}_pythia8.log
    mv ${NEW_STEERINGFILE} ${OUTPUT_DATADIR}/${OUTPUT_DIR_NAME}/steering${PROCESS}
fi


echo "TtbarEventGeneration::INFO: Finished copying output files."

# Exit message.
echo "TtbarEventGeneration::INFO: Finished running. Exiting."