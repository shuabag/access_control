#!/bin/bash

# Check if the script is run as root
if [[ $EUID -ne 0 ]]; then
    echo "Error: This script must be run as root (or with sudo privileges)." >&2
    exit 1
fi

# Variables
COURSE_CODE="cybr371"
NUM_STUDENTS=105
ASSESSMENTS=("lab1" "lab2" "lab3" "lab4" "lab5" "assignment1" "assignment2" "midterm" "final") 
TUTORS=("aarthi" "james" "nikita" "vahid")
LECTURERS=("arman" "ian")

#Creating the groups including extra groups to cover the entire userbase and teaching staff
groupadd lecturers
groupadd tutors
groupadd students 
groupadd university
groupadd teaching_staff

echo "Creating users for students..."
# Create student users (without home directories)
for i in $(seq -w 1 $NUM_STUDENTS); do
    STUDENT="student$i"
    useradd --no-create-home --no-user-group -G students,university "$STUDENT"
done


# Base course directory, everyone is given execute so they can traverse the file system
COURSE_DIR="/courses/$COURSE_CODE"
echo "Creating directory structure..."
# Ensure the base course directory exists
mkdir -p "$COURSE_DIR"
chown :university "$COURSE_DIR"
chmod 710 "$COURSE_DIR"
# Create the grades directory
GRADES_DIR="$COURSE_DIR/grades"
mkdir -p "$GRADES_DIR"
chown :teaching_staff "$GRADES_DIR"
chmod 750 "$GRADES_DIR"
touch "$GRADES_DIR/grades.xlsx"
chown :teaching_staff "$GRADES_DIR/grades.xlsx"
chmod 660 "$GRADES_DIR/grades.xlsx"
# Create the assessments directory and sub-directories
ASSESSMENTS_DIR="$COURSE_DIR/assessments"
mkdir -p "$ASSESSMENTS_DIR"
chown :university "$ASSESSMENTS_DIR"
chmod 710 "$ASSESSMENTS_DIR"
for assess in "${ASSESSMENTS[@]}"; do
    #once the file has been created we give the whole userbase read and execute permissiom
    mkdir -p "$ASSESSMENTS_DIR/$assess"
    chown :university "$ASSESSMENTS_DIR/$assess"
    chmod 710 "$ASSESSMENTS_DIR/$assess"
    #then we give the lecturers group ownership and finally give all the rest of the users read permission so the lecturers have their read and write while everyone else can just read
    touch "$ASSESSMENTS_DIR/$assess/questions.pdf"
    chown :lecturers "$ASSESSMENTS_DIR/$assess/questions.pdf"
    chmod 760 "$ASSESSMENTS_DIR/$assess/questions.pdf"
    setfacl -m g:university:r-- "$ASSESSMENTS_DIR/$assess/questions.pdf"
    #we do the same here but just the tutors can read instead of the whole userbase
    touch "$ASSESSMENTS_DIR/$assess/solutions.pdf"
    chown :lecturers "$ASSESSMENTS_DIR/$assess/solutions.pdf"
    chmod 760 "$ASSESSMENTS_DIR/$assess/solutions.pdf"
    setfacl -m g:tutors:r-- "$ASSESSMENTS_DIR/$assess/solutions.pdf"
done

# Create the submissions directory where assessments contain student subdirectories
SUBMISSIONS_DIR="$COURSE_DIR/submissions"
mkdir -p "$SUBMISSIONS_DIR"
chown :university "$SUBMISSIONS_DIR"
chmod 710 "$SUBMISSIONS_DIR"
for assess in "${ASSESSMENTS[@]}"; do
    ASSESS_SUBDIR="$SUBMISSIONS_DIR/$assess"
    mkdir -p "$ASSESS_SUBDIR"
    chown :university "$ASSESS_SUBDIR"
    chmod 710 "$ASSESS_SUBDIR"
    for i in $(seq -w 1 $NUM_STUDENTS); do
    #here we give each student the default facl of rwx and teaching staff r-x so that any file or subdirectory that is created in the directory can be accessed by both of them
    #, then we give the student rwx and staff r-x on the directory itself so students can delete files and the staff can access the file itself.
        STUDENT="student$i"
        STUDENT_SUBDIR="$ASSESS_SUBDIR/$STUDENT"
        mkdir -p "$STUDENT_SUBDIR"
        chown $STUDENT:teaching_staff "$STUDENT_SUBDIR"
        chmod 750 "$STUDENT_SUBDIR"
        setfacl -d -m u:$STUDENT:rwx "$STUDENT_SUBDIR"
        setfacl -d -m g:teaching_staff:r-x "$STUDENT_SUBDIR"
    done
done



echo "Creating users for lecturers..."
# Create lecturer users (without home directories)
for lecturer in "${LECTURERS[@]}" ; do
    useradd --no-create-home --no-user-group -G lecturers,teaching_staff,university "$lecturer" 
done

echo "Creating users for tutors..."
# Create tutor users (without home directories)
for tutor in "${TUTORS[@]}" ; do
    useradd --no-create-home --no-user-group -G tutors,teaching_staff,university "$tutor"
done


echo "Initial directory structure (for layout 3) and users created."
