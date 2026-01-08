USE tobacco_survey;

-- FACT TABLE INDEXES

CREATE UNIQUE INDEX uq_fact_state_area_indicator
ON fact_tobacco (state_id, area_id, indicator_id);

CREATE INDEX fk_fact_area
ON fact_tobacco (area_id);

CREATE INDEX fk_fact_indicator
ON fact_tobacco (indicator_id);

-- Staging lookup helpers
CREATE INDEX idx_raw_state ON tobacco_raw (state_ut);
CREATE INDEX idx_raw_area  ON tobacco_raw (area);
