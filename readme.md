# IDS Project: Library Management System
**Phase 4 – Database Implementation & Advanced Objects**

## Authors
- xzacekp00
- xtichyt00

## Overview
This project implements a relational database for a library management system in Oracle SQL. It focuses on clean data modeling using specialization/generalization hierarchies and automates complex library business logic through triggers and procedures.

## Database Design
The system uses **Class Table Inheritance** (Shared Primary Keys) to handle specialized entities:
* **Identity Hierarchy:** `library_user` (Supertype) → `library_worker` (Subtype).
* **Content Hierarchy:** `title` (Supertype) → `book` / `magazine` (Subtypes).
* **Inventory:** Uses a `specimen` table to track individual physical copies of a single title.



## Core Functionalities

### 1. Automation via Triggers
* **Primary Keys:** All tables (except those using natural IDs) use sequences and triggers for automatic ID generation.
* **Reservation Lifecycle:** When a borrowing record is inserted, the `trg_reservation_fulfilled` trigger automatically sets the corresponding reservation status to 'Fulfilled'.
* **Penalty System:** The `trg_overdue_fine` trigger automatically generates a fine of 100 CZK whenever a borrowing status is updated to 'Overdue'.



### 2. Logic via Stored Procedures
* **`list_users_with_fines`:** Uses a cursor to aggregate and display all users with unpaid balances.
* **`pay_fine(p_fine_id)`:** Validates and processes fine payments, updating the `paid` status and providing console feedback.

### 3. Performance & Collaboration
* **Materialized View:** `mv_user_reservation` provides a pre-computed snapshot of active reservations for faster reporting.
* **Permissions:** A full set of `GRANT` statements is included to allow seamless collaboration between team members (`xzacekp00` and `xtichyt00`).

## Setup & Testing
1. **Clean Start:** The script drops all existing objects to prevent conflicts.
2. **Schema Creation:** Creates tables with `CHECK` constraints and `REGEXP_LIKE` for data integrity (e.g., birth numbers and ISBN formats).
3. **Data Population:** Inserts representative sample data for all entities.
4. **Verification:** Includes demonstration queries that prove triggers and procedures work as intended.

> **Note:** To see procedure outputs, ensure you run `SET SERVEROUTPUT ON;` in your Oracle environment before execution.