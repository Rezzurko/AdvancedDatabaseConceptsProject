/*
=================================================
COMP 214 - Advanced Database Concepts

Project: Hospital Management System

Group Members:
- Michael Borromeo
- Noah Marie Giberson
- Juan Andres
- Wenbo Lin

File Name:
HospitalManagementSystemDemo.sql

Description:
Hospital Management System demonstration script.

=================================================
*/

SET SERVEROUTPUT ON;

SAVEPOINT demo_start;

-- FUNCTION fn_ha_patient_total_billing

-- SUCCESS: patient 1 ->  250
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC DBMS_OUTPUT.PUT_LINE('Total billing for patient 1 = ' || hospital_assignment_pkg.fn_ha_patient_total_billing(1));

-- SUCCESS: Bill 1 cancelled ->  0
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
SAVEPOINT sp_billing;
UPDATE HOSPITAL_ASSIGNMENT_BILLING SET Payment_Status = 'Cancelled' WHERE Bill_ID = 1;
EXEC DBMS_OUTPUT.PUT_LINE('Total billing for patient 1 after cancelling bill 1 = ' || hospital_assignment_pkg.fn_ha_patient_total_billing(1));
ROLLBACK TO sp_billing;

-- FAILURE: NULL patient id (-20021)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC DBMS_OUTPUT.PUT_LINE('Result: ' || hospital_assignment_pkg.fn_ha_patient_total_billing(NULL));

-- FAILURE: patient does not exist (-20021)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC DBMS_OUTPUT.PUT_LINE('Result: ' || hospital_assignment_pkg.fn_ha_patient_total_billing(999));

-- FUNCTION fn_ha_check_doctor_dept

-- SUCCESS: doctor 1 belongs to department 1 ->  VALID
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC DBMS_OUTPUT.PUT_LINE('Doctor 1 / Department 1 = ' || hospital_assignment_pkg.fn_ha_check_doctor_dept(1, 1));

-- SUCCESS: doctor 1 is not in department 2 ->  INVALID
EXEC DBMS_OUTPUT.PUT_LINE('Doctor 1 / Department 2 = ' || hospital_assignment_pkg.fn_ha_check_doctor_dept(1, 2));

-- 2C. FAILURE: NULL department (-20023)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC DBMS_OUTPUT.PUT_LINE('Result: ' || hospital_assignment_pkg.fn_ha_check_doctor_dept(1, NULL));

-- FAILURE: doctor does not exist (-20022)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC DBMS_OUTPUT.PUT_LINE('Result: ' || hospital_assignment_pkg.fn_ha_check_doctor_dept(999, 1));

-- UNIT 3: PROCEDURE pr_ha_doctor_appointments

-- SUCCESS: list all appointments for doctor 1, then show the public package variable g_last_procedure
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC hospital_assignment_pkg.pr_ha_doctor_appointments(1);
EXEC DBMS_OUTPUT.PUT_LINE('Public package variable g_last_procedure = ' || hospital_assignment_pkg.g_last_procedure);

-- FAILURE: doctor does not exist (-20001)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC hospital_assignment_pkg.pr_ha_doctor_appointments(999);

-- UNIT 4: PROCEDURE pr_ha_update_appointment_status

-- SUCCESS: appointment 9 (Scheduled) -> status 3 (Cancelled)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
SELECT a.Appointment_ID, a.Status_ID, s.Status_Name
  FROM HOSPITAL_ASSIGNMENT_APPOINTMENTS a
  JOIN HOSPITAL_ASSIGNMENT_APPOINTMENT_STATUS s ON a.Status_ID = s.Status_ID
 WHERE a.Appointment_ID = 9;
EXEC hospital_assignment_pkg.pr_ha_update_appointment_status(9, 3);
SELECT a.Appointment_ID, a.Status_ID, s.Status_Name
  FROM HOSPITAL_ASSIGNMENT_APPOINTMENTS a
  JOIN HOSPITAL_ASSIGNMENT_APPOINTMENT_STATUS s ON a.Status_ID = s.Status_ID
 WHERE a.Appointment_ID = 9;

-- FAILURE: appointment does not exist (-20003)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC hospital_assignment_pkg.pr_ha_update_appointment_status(999, 2);

-- FAILURE: status does not exist (-20004)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC hospital_assignment_pkg.pr_ha_update_appointment_status(1, 99);

-- FAILURE: appointment has same status (-20005)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC hospital_assignment_pkg.pr_ha_update_appointment_status(1, 1);

-- UNIT 5: VIEW vw_ha_patient_billing_summary

-- SUCCESS: view returns each patient with total active billing
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
SELECT * FROM vw_ha_patient_billing_summary ORDER BY Patient_ID;

-- SUCCESS: view reflects data changes 
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
SAVEPOINT sp_view;
UPDATE HOSPITAL_ASSIGNMENT_BILLING SET Payment_Status = 'Cancelled' WHERE Bill_ID = 1;
SELECT * FROM vw_ha_patient_billing_summary WHERE Patient_ID = 1;
ROLLBACK TO sp_view;

-- FAILURE: a patient does not exist -> view returns no rows.
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
SELECT * FROM vw_ha_patient_billing_summary WHERE Patient_ID = 999;

-- UNIT 6: TRIGGER trg_ha_validate_doctor_department

-- SUCCESS: INSERT appointment, doctor 1 with department 1 
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
INSERT INTO HOSPITAL_ASSIGNMENT_APPOINTMENTS
    (Appointment_ID, Patient_ID, Doctor_ID, Department_ID, Status_ID, Appointment_Date, Notes)
VALUES (9001, 1, 1, 1, 1, SYSDATE + 7, 'Demo appointment');

-- SUCCESS: UPDATE appointment 9001 to doctor 6 (also department 1)
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
UPDATE HOSPITAL_ASSIGNMENT_APPOINTMENTS SET Doctor_ID = 6 WHERE Appointment_ID = 9001;

-- FAILURE: INSERT doctor 1 (dept 1) with department 2 -> -20011
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
INSERT INTO HOSPITAL_ASSIGNMENT_APPOINTMENTS
    (Appointment_ID, Patient_ID, Doctor_ID, Department_ID, Status_ID, Appointment_Date, Notes)
VALUES (9002, 2, 1, 2, 1, SYSDATE + 7, 'Mismatched department');

-- FAILURE: INSERT with doctor that does not exist -> -20012
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
INSERT INTO HOSPITAL_ASSIGNMENT_APPOINTMENTS
    (Appointment_ID, Patient_ID, Doctor_ID, Department_ID, Status_ID, Appointment_Date, Notes)
VALUES (9003, 2, 999, 1, 1, SYSDATE + 7, 'Unknown doctor');

-- FAILURE: UPDATE appointment 9001 to doctor 2 (dept 2) while department stays 1 -> -20011
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
UPDATE HOSPITAL_ASSIGNMENT_APPOINTMENTS SET Doctor_ID = 2 WHERE Appointment_ID = 9001;

-- UNIT 7: TRIGGER trg_ha_appointment_audit 

-- SUCCESS: INSERT NULL->1, UPDATE 1->2, DELETE 2->NULL.
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
EXEC hospital_assignment_pkg.pr_ha_update_appointment_status(9001, 2);
DELETE FROM HOSPITAL_ASSIGNMENT_APPOINTMENTS WHERE Appointment_ID = 9001;
SELECT Audit_ID, Appointment_ID, Action_Type, Old_Status, New_Status, Changed_By
  FROM HOSPITAL_ASSIGNMENT_APPOINTMENT_AUDIT
 WHERE Appointment_ID = 9001
 ORDER BY Audit_ID;

-- FAILURE: a rejected operation not logged.
SELECT USER AS connected_as, SYSDATE AS run_on FROM dual;
SELECT COUNT(*) AS audit_rows_for_rejected
  FROM HOSPITAL_ASSIGNMENT_APPOINTMENT_AUDIT
 WHERE Appointment_ID IN (9002, 9003);

ROLLBACK TO demo_start;
ROLLBACK;