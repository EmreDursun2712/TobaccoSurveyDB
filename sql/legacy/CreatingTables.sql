CREATE DATABASE tobacco_survey
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE tobacco_survey;

-- ============================================================
-- 1) STAGING (Raw/Wide) Table
-- ============================================================
CREATE TABLE tobacco_raw (
  state_ut VARCHAR(100) NOT NULL,
  area     VARCHAR(20)  NOT NULL,
  col001 DECIMAL(10,2) NULL,
  col002 DECIMAL(10,2) NULL,
  col003 DECIMAL(10,2) NULL,
  col004 DECIMAL(10,2) NULL,
  col005 DECIMAL(10,2) NULL,
  col006 DECIMAL(10,2) NULL,
  col007 DECIMAL(10,2) NULL,
  col008 DECIMAL(10,2) NULL,
  col009 DECIMAL(10,2) NULL,
  col010 DECIMAL(10,2) NULL,
  col011 DECIMAL(10,2) NULL,
  col012 DECIMAL(10,2) NULL,
  col013 DECIMAL(10,2) NULL,
  col014 DECIMAL(10,2) NULL,
  col015 DECIMAL(10,2) NULL,
  col016 DECIMAL(10,2) NULL,
  col017 DECIMAL(10,2) NULL,
  col018 DECIMAL(10,2) NULL,
  col019 DECIMAL(10,2) NULL,
  col020 DECIMAL(10,2) NULL,
  col021 DECIMAL(10,2) NULL,
  col022 DECIMAL(10,2) NULL,
  col023 DECIMAL(10,2) NULL,
  col024 DECIMAL(10,2) NULL,
  col025 DECIMAL(10,2) NULL,
  col026 DECIMAL(10,2) NULL,
  col027 DECIMAL(10,2) NULL,
  col028 DECIMAL(10,2) NULL,
  col029 DECIMAL(10,2) NULL,
  col030 DECIMAL(10,2) NULL,
  col031 DECIMAL(10,2) NULL,
  col032 DECIMAL(10,2) NULL,
  col033 DECIMAL(10,2) NULL,
  col034 DECIMAL(10,2) NULL,
  col035 DECIMAL(10,2) NULL,
  col036 DECIMAL(10,2) NULL,
  col037 DECIMAL(10,2) NULL,
  col038 DECIMAL(10,2) NULL,
  col039 DECIMAL(10,2) NULL,
  col040 DECIMAL(10,2) NULL,
  col041 DECIMAL(10,2) NULL,
  col042 DECIMAL(10,2) NULL,
  col043 DECIMAL(10,2) NULL,
  col044 DECIMAL(10,2) NULL,
  col045 DECIMAL(10,2) NULL,
  col046 DECIMAL(10,2) NULL,
  col047 DECIMAL(10,2) NULL,
  col048 DECIMAL(10,2) NULL,
  col049 DECIMAL(10,2) NULL,
  col050 DECIMAL(10,2) NULL,
  col051 DECIMAL(10,2) NULL,
  col052 DECIMAL(10,2) NULL,
  col053 DECIMAL(10,2) NULL,
  col054 DECIMAL(10,2) NULL,
  col055 DECIMAL(10,2) NULL,
  col056 DECIMAL(10,2) NULL,
  col057 DECIMAL(10,2) NULL,
  PRIMARY KEY (state_ut, area)
) ENGINE=InnoDB;

-- ============================================================
-- 2) DIMENSIONS (3NF)
-- ============================================================
CREATE TABLE state (
  state_id   INT NOT NULL,          
  state_name VARCHAR(100) NOT NULL, 
  PRIMARY KEY (state_id),
  UNIQUE KEY uq_state_name (state_name)
) ENGINE=InnoDB;

CREATE TABLE area (
  area_id   INT NOT NULL,           
  area_name VARCHAR(20) NOT NULL,   
  PRIMARY KEY (area_id),
  UNIQUE KEY uq_area_name (area_name)
) ENGINE=InnoDB;

CREATE TABLE indicator (
  indicator_id    INT NOT NULL,         
  indicator_code  VARCHAR(10) NOT NULL, 
  indicator_label VARCHAR(255) NOT NULL,
  unit            VARCHAR(50) NULL,     
  PRIMARY KEY (indicator_id),
  UNIQUE KEY uq_indicator_code (indicator_code)
) ENGINE=InnoDB;

-- ============================================================
-- 3) FACT TABLE
-- ============================================================
CREATE TABLE fact_tobacco (
  fact_id      BIGINT NOT NULL AUTO_INCREMENT, 
  state_id     INT NOT NULL,                   
  area_id      INT NOT NULL,                   
  indicator_id INT NOT NULL,                   
  value        DECIMAL(10,2) NULL,             
  PRIMARY KEY (fact_id),
  UNIQUE KEY uq_fact_grain (state_id, area_id, indicator_id),
  CONSTRAINT fk_fact_state     FOREIGN KEY (state_id)     REFERENCES state(state_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_fact_area      FOREIGN KEY (area_id)      REFERENCES area(area_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_fact_indicator FOREIGN KEY (indicator_id) REFERENCES indicator(indicator_id)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
