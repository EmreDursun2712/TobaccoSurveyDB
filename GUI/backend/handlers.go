package main

import (
	"database/sql"
	"encoding/json"
	"errors"
	"net/http"
	"strconv"
	"strings"

	"github.com/go-sql-driver/mysql"
)

type Server struct {
	db *sql.DB
}

type QueryDef struct {
	ID          string `json:"id"`
	Title       string `json:"title"`
	Description string `json:"description"`
	Kind        string `json:"kind"` // "scalar" | "rows" | "proc"
}

// Safe catalog: frontend never sends SQL text.
var queryCatalog = []QueryDef{
	{ID: "count_rows_raw", Title: "Row count (tobacco_raw)", Description: "SELECT COUNT(*) FROM tobacco_raw", Kind: "scalar"},
	{ID: "distinct_states_raw", Title: "Distinct states (tobacco_raw)", Description: "SELECT COUNT(DISTINCT state_ut) FROM tobacco_raw", Kind: "scalar"},
	{ID: "column_count_raw", Title: "Column count (tobacco_raw)", Description: "How many columns exist in the raw wide table", Kind: "scalar"},
	{ID: "indicator_col_count_raw", Title: "Indicator columns col001..col057", Description: "How many columns match col### in tobacco_raw", Kind: "scalar"},

	{ID: "q1_avg_current_tobacco_by_area", Title: "Q1 AVG Current tobacco users (%) by Area", Description: "AVG of col002 across states, grouped by area", Kind: "rows"},
	{ID: "q2_avg_ever_tobacco_by_state", Title: "Q2 AVG Ever tobacco users (%) by State", Description: "AVG of col001 across areas, grouped by state", Kind: "rows"},
	{ID: "q3_max_current_cigarette_by_state", Title: "Q3 MAX Current cigarette users (%) by State", Description: "MAX of col006 across areas, grouped by state", Kind: "rows"},
	{ID: "q4_min_median_age_cigarette_by_state", Title: "Q4 MIN Median age initiation Cigarette by State", Description: "MIN of col013 across areas, grouped by state", Kind: "rows"},
	{ID: "q5_sum_current_smokeless_by_area", Title: "Q5 SUM Current smokeless tobacco users (%) by Area", Description: "SUM of col010 across states, grouped by area", Kind: "rows"},
	{ID: "q6_count_indicators_gt20_by_state", Title: "Q6 COUNT Distinct indicators (value > 20) by State", Description: "Counts indicators with f.value > 20 per state", Kind: "rows"},
	{ID: "q7_avg_exposure_home_public_by_area", Title: "Q7 AVG Exposure to smoke at home/public by Area", Description: "AVG of col028 across states, grouped by area", Kind: "rows"},
	{ID: "q8_avg_tobacco_related_by_state", Title: "Q8 AVG tobacco-related indicators by State", Description: "AVG of indicators whose label includes tobacco and users/smokers", Kind: "rows"},
	{ID: "q9_max_value_by_indicator", Title: "Q9 MAX value observed by Indicator", Description: "For each indicator_code, max value across dataset", Kind: "rows"},
	{ID: "q10_observation_count_by_indicator", Title: "Q10 Observation count by Indicator", Description: "For each indicator_code, how many fact rows exist", Kind: "rows"},

	{ID: "view_current_tobacco_top_urban", Title: "View: Top Urban current tobacco users", Description: "From v_current_tobacco_users where area='Urban' order by desc", Kind: "rows"},
	{ID: "sp_demo_count_over_min", Title: "Stored Proc: count observations over min", Description: "CALL sp_count_observations_over_min(code, min, @cnt)", Kind: "proc"},
}

func withCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		// Same-origin is enough for this project (frontend served by same server),
		// but CORS makes local dev easier if you later separate them.
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		w.Header().Set("Access-Control-Allow-Methods", "GET,POST,PUT,DELETE,OPTIONS")

		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

func readJSON(r *http.Request, dst any) error {
	dec := json.NewDecoder(r.Body)
	dec.DisallowUnknownFields()
	return dec.Decode(dst)
}

func (s *Server) health(w http.ResponseWriter, r *http.Request) {
	var dbName string
	_ = s.db.QueryRow("SELECT DATABASE()").Scan(&dbName)
	writeJSON(w, 200, map[string]any{"ok": true, "db": dbName})
}

/* GET /api/queries -> list predefined queries */
func (s *Server) listQueries(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, 200, queryCatalog)
}

/* GET /api/run?id=... -> run predefined query */
func (s *Server) runQuery(w http.ResponseWriter, r *http.Request) {
	id := r.URL.Query().Get("id")

	switch id {
	// ===== scalar demos =====
	case "count_rows_raw":
		var cnt int
		if err := s.db.QueryRow(`SELECT COUNT(*) FROM tobacco_raw`).Scan(&cnt); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		writeJSON(w, 200, map[string]any{"id": id, "result": cnt})

	case "distinct_states_raw":
		var cnt int
		if err := s.db.QueryRow(`SELECT COUNT(DISTINCT state_ut) FROM tobacco_raw`).Scan(&cnt); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		writeJSON(w, 200, map[string]any{"id": id, "result": cnt})

	case "column_count_raw":
		var cnt int
		if err := s.db.QueryRow(`
			SELECT COUNT(*) AS column_count
			FROM information_schema.columns
			WHERE table_schema = DATABASE()
			  AND table_name = 'tobacco_raw'`).Scan(&cnt); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		writeJSON(w, 200, map[string]any{"id": id, "result": cnt})

	case "indicator_col_count_raw":
		var cnt int
		if err := s.db.QueryRow(`
			SELECT COUNT(*) AS indicator_column_count
			FROM information_schema.columns
			WHERE table_schema = DATABASE()
			  AND table_name = 'tobacco_raw'
			  AND column_name REGEXP '^col[0-9]{3}$'`).Scan(&cnt); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		writeJSON(w, 200, map[string]any{"id": id, "result": cnt})

	// ===== your 10Questions.sql =====
	case "q1_avg_current_tobacco_by_area":
		s.runRows(w, id, `
			SELECT a.area_name, AVG(f.value) AS avg_current_tobacco_users_pct
			FROM fact_tobacco f
			JOIN area a      ON a.area_id = f.area_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE i.indicator_code = 'col002'
			GROUP BY a.area_name
			ORDER BY a.area_name`)

	case "q2_avg_ever_tobacco_by_state":
		s.runRows(w, id, `
			SELECT s.state_name, AVG(f.value) AS avg_ever_tobacco_users_pct
			FROM fact_tobacco f
			JOIN state s     ON s.state_id = f.state_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE i.indicator_code = 'col001'
			GROUP BY s.state_name
			ORDER BY s.state_name`)

	case "q3_max_current_cigarette_by_state":
		s.runRows(w, id, `
			SELECT s.state_name, MAX(f.value) AS max_current_cigarette_users_pct
			FROM fact_tobacco f
			JOIN state s     ON s.state_id = f.state_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE i.indicator_code = 'col006'
			GROUP BY s.state_name
			ORDER BY max_current_cigarette_users_pct DESC`)

	case "q4_min_median_age_cigarette_by_state":
		s.runRows(w, id, `
			SELECT s.state_name, MIN(f.value) AS min_median_age_initiation_cigarette_years
			FROM fact_tobacco f
			JOIN state s     ON s.state_id = f.state_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE i.indicator_code = 'col013'
			GROUP BY s.state_name
			ORDER BY min_median_age_initiation_cigarette_years ASC`)

	case "q5_sum_current_smokeless_by_area":
		s.runRows(w, id, `
			SELECT a.area_name, SUM(f.value) AS sum_current_smokeless_tobacco_users_pct
			FROM fact_tobacco f
			JOIN area a      ON a.area_id = f.area_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE i.indicator_code = 'col010'
			GROUP BY a.area_name
			ORDER BY a.area_name`)

	case "q6_count_indicators_gt20_by_state":
		s.runRows(w, id, `
			SELECT s.state_name, COUNT(DISTINCT f.indicator_id) AS indicator_count_value_gt_20
			FROM fact_tobacco f
			JOIN state s ON s.state_id = f.state_id
			WHERE f.value > 20
			GROUP BY s.state_name
			ORDER BY indicator_count_value_gt_20 DESC`)

	case "q7_avg_exposure_home_public_by_area":
		s.runRows(w, id, `
			SELECT a.area_name, AVG(f.value) AS avg_exposure_home_public_pct
			FROM fact_tobacco f
			JOIN area a      ON a.area_id = f.area_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE i.indicator_code = 'col028'
			GROUP BY a.area_name
			ORDER BY a.area_name`)

	case "q8_avg_tobacco_related_by_state":
		s.runRows(w, id, `
			SELECT s.state_name, AVG(f.value) AS avg_tobacco_use_related_indicators
			FROM fact_tobacco f
			JOIN state s     ON s.state_id = f.state_id
			JOIN indicator i ON i.indicator_id = f.indicator_id
			WHERE LOWER(TRIM(i.indicator_label)) LIKE '%tobacco%'
			  AND (
			       LOWER(TRIM(i.indicator_label)) LIKE '%users%'
			    OR LOWER(TRIM(i.indicator_label)) LIKE '%smokers%'
			  )
			GROUP BY s.state_name
			ORDER BY avg_tobacco_use_related_indicators DESC`)

	case "q9_max_value_by_indicator":
		s.runRows(w, id, `
			SELECT i.indicator_code, TRIM(i.indicator_label) AS indicator_label, MAX(f.value) AS max_value_across_all
			FROM fact_tobacco f
			JOIN indicator i ON i.indicator_id = f.indicator_id
			GROUP BY i.indicator_code, TRIM(i.indicator_label)
			ORDER BY max_value_across_all DESC`)

	case "q10_observation_count_by_indicator":
		s.runRows(w, id, `
			SELECT i.indicator_code, TRIM(i.indicator_label) AS indicator_label, COUNT(*) AS observation_count
			FROM fact_tobacco f
			JOIN indicator i ON i.indicator_id = f.indicator_id
			GROUP BY i.indicator_code, TRIM(i.indicator_label)
			ORDER BY observation_count DESC`)

	// ===== view demo =====
	case "view_current_tobacco_top_urban":
		s.runRows(w, id, `
			SELECT *
			FROM v_current_tobacco_users
			WHERE area = 'Urban'
			ORDER BY current_tobacco_users_pct DESC
			LIMIT 10`)

	// ===== stored proc demo =====
	case "sp_demo_count_over_min":
		indicatorCode := r.URL.Query().Get("code")
		if indicatorCode == "" {
			indicatorCode = "col002"
		}
		minVStr := r.URL.Query().Get("min")
		if minVStr == "" {
			minVStr = "20.00"
		}
		minV, err := strconv.ParseFloat(minVStr, 64)
		if err != nil {
			writeJSON(w, 400, map[string]any{"error": "min must be a number"})
			return
		}

		if _, err := s.db.Exec(`SET @cnt := 0`); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		if _, err := s.db.Exec(`CALL sp_count_observations_over_min(?, ?, @cnt)`, indicatorCode, minV); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		var cnt int
		if err := s.db.QueryRow(`SELECT @cnt`).Scan(&cnt); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		writeJSON(w, 200, map[string]any{"id": id, "code": indicatorCode, "min": minV, "result_count": cnt})

	default:
		writeJSON(w, 400, map[string]any{"error": "unknown query id"})
	}
}

func (s *Server) runRows(w http.ResponseWriter, id string, query string) {
	rows, err := s.db.Query(query)
	if err != nil {
		writeJSON(w, 500, map[string]any{"id": id, "error": err.Error()})
		return
	}
	defer rows.Close()

	cols, err := rows.Columns()
	if err != nil {
		writeJSON(w, 500, map[string]any{"id": id, "error": err.Error()})
		return
	}

	outRows := make([]map[string]any, 0, 64)
	for rows.Next() {
		// Scan each row as []any, then convert types for JSON.
		raw := make([]any, len(cols))
		ptrs := make([]any, len(cols))
		for i := range raw {
			ptrs[i] = &raw[i]
		}
		if err := rows.Scan(ptrs...); err != nil {
			writeJSON(w, 500, map[string]any{"id": id, "error": err.Error()})
			return
		}
		m := map[string]any{}
		for i, c := range cols {
			v := raw[i]
			switch t := v.(type) {
			case nil:
				m[c] = nil
			case []byte:
				// MySQL returns DECIMAL/VARCHAR often as []byte
				m[c] = string(t)
			default:
				m[c] = t
			}
		}
		outRows = append(outRows, m)
	}
	if err := rows.Err(); err != nil {
		writeJSON(w, 500, map[string]any{"id": id, "error": err.Error()})
		return
	}
	writeJSON(w, 200, map[string]any{"id": id, "columns": cols, "rows": outRows})
}

// ===== CRUD on fact_tobacco =====

type Fact struct {
	FactID      int      `json:"fact_id"`
	StateID     int      `json:"state_id"`
	AreaID      int      `json:"area_id"`
	IndicatorID int      `json:"indicator_id"`
	Value       *float64 `json:"value"`
}

/* GET /api/facts?limit=20 */
func (s *Server) listFacts(w http.ResponseWriter, r *http.Request) {
	limit := clampInt(queryInt(r, "limit", 20), 1, 200)

	rows, err := s.db.Query(`
		SELECT fact_id, state_id, area_id, indicator_id, value
		FROM fact_tobacco
		ORDER BY fact_id DESC
		LIMIT ?`, limit)
	if err != nil {
		writeJSON(w, 500, map[string]any{"error": err.Error()})
		return
	}
	defer rows.Close()

	out := []Fact{}
	for rows.Next() {
		var f Fact
		var v sql.NullFloat64
		if err := rows.Scan(&f.FactID, &f.StateID, &f.AreaID, &f.IndicatorID, &v); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		if v.Valid {
			x := v.Float64
			f.Value = &x
		}
		out = append(out, f)
	}
	writeJSON(w, 200, out)
}

/* POST /api/facts  body: {state_id, area_id, indicator_id, value} */
func (s *Server) createFact(w http.ResponseWriter, r *http.Request) {
	type In struct {
		StateID     int     `json:"state_id"`
		AreaID      int     `json:"area_id"`
		IndicatorID int     `json:"indicator_id"`
		Value       float64 `json:"value"`
	}
	var in In
	if err := readJSON(r, &in); err != nil {
		writeJSON(w, 400, map[string]any{"error": "invalid json"})
		return
	}
	if in.StateID <= 0 || in.AreaID <= 0 || in.IndicatorID <= 0 {
		writeJSON(w, 400, map[string]any{"error": "state_id, area_id, indicator_id must be > 0"})
		return
	}

	// Optional: FK existence check for nicer errors (teacher-friendly)
	if ok, err := s.exists("state", "state_id", in.StateID); err != nil || !ok {
		writeJSON(w, 400, map[string]any{"error": "invalid state_id"})
		return
	}
	if ok, err := s.exists("area", "area_id", in.AreaID); err != nil || !ok {
		writeJSON(w, 400, map[string]any{"error": "invalid area_id"})
		return
	}
	if ok, err := s.exists("indicator", "indicator_id", in.IndicatorID); err != nil || !ok {
		writeJSON(w, 400, map[string]any{"error": "invalid indicator_id"})
		return
	}

	res, err := s.db.Exec(
		`INSERT INTO fact_tobacco (state_id, area_id, indicator_id, value) VALUES (?,?,?,?)`,
		in.StateID, in.AreaID, in.IndicatorID, in.Value,
	)
	if err != nil {
		// Nice handling for UNIQUE (state_id, area_id, indicator_id)
		var me *mysql.MySQLError
		if errors.As(err, &me) && me.Number == 1062 {
			writeJSON(w, 409, map[string]any{"error": "duplicate (state_id, area_id, indicator_id) - choose a different combo or update existing row"})
			return
		}
		writeJSON(w, 500, map[string]any{"error": err.Error()})
		return
	}
	id, _ := res.LastInsertId()
	writeJSON(w, 201, map[string]any{"fact_id": id})
}

/* PUT /api/facts?id=123 body: {value: 45.67} */
func (s *Server) updateFact(w http.ResponseWriter, r *http.Request) {
	id := queryInt(r, "id", 0)
	if id <= 0 {
		writeJSON(w, 400, map[string]any{"error": "missing id"})
		return
	}

	type In struct {
		Value float64 `json:"value"`
	}
	var in In
	if err := readJSON(r, &in); err != nil {
		writeJSON(w, 400, map[string]any{"error": "invalid json"})
		return
	}

	res, err := s.db.Exec(`UPDATE fact_tobacco SET value = ? WHERE fact_id = ?`, in.Value, id)
	if err != nil {
		writeJSON(w, 500, map[string]any{"error": err.Error()})
		return
	}
	aff, _ := res.RowsAffected()
	if aff == 0 {
		writeJSON(w, 404, map[string]any{"error": "fact_id not found"})
		return
	}
	writeJSON(w, 200, map[string]any{"updated_fact_id": id})
}

/* DELETE /api/facts?id=123 */
func (s *Server) deleteFact(w http.ResponseWriter, r *http.Request) {
	id := queryInt(r, "id", 0)
	if id <= 0 {
		writeJSON(w, 400, map[string]any{"error": "missing id"})
		return
	}

	res, err := s.db.Exec(`DELETE FROM fact_tobacco WHERE fact_id = ?`, id)
	if err != nil {
		writeJSON(w, 500, map[string]any{"error": err.Error()})
		return
	}
	aff, _ := res.RowsAffected()
	if aff == 0 {
		writeJSON(w, 404, map[string]any{"error": "fact_id not found"})
		return
	}
	writeJSON(w, 200, map[string]any{"deleted_fact_id": id})
}

// ===== dimension helpers =====

type KV struct {
	ID   int    `json:"id"`
	Name string `json:"name"`
}

func (s *Server) listStates(w http.ResponseWriter, r *http.Request) {
	s.listKV(w, `SELECT state_id, state_name FROM state ORDER BY state_name`, "state_id", "state_name")
}
func (s *Server) listAreas(w http.ResponseWriter, r *http.Request) {
	s.listKV(w, `SELECT area_id, area_name FROM area ORDER BY area_id`, "area_id", "area_name")
}
func (s *Server) listIndicators(w http.ResponseWriter, r *http.Request) {
	// optional filter by codes: /api/indicators?codes=col001,col002
	codes := strings.TrimSpace(r.URL.Query().Get("codes"))
	if codes == "" {
		s.listKV(w, `SELECT indicator_id, CONCAT(indicator_code, ' - ', TRIM(indicator_label)) AS name
		             FROM indicator ORDER BY indicator_id`, "indicator_id", "name")
		return
	}
	parts := strings.Split(codes, ",")
	args := make([]any, 0, len(parts))
	place := make([]string, 0, len(parts))
	for _, p := range parts {
		p = strings.TrimSpace(p)
		if p == "" {
			continue
		}
		place = append(place, "?")
		args = append(args, p)
	}
	if len(place) == 0 {
		writeJSON(w, 400, map[string]any{"error": "codes is empty"})
		return
	}
	q := `SELECT indicator_id, CONCAT(indicator_code, ' - ', TRIM(indicator_label)) AS name
	      FROM indicator
	      WHERE indicator_code IN (` + strings.Join(place, ",") + `)
	      ORDER BY indicator_id`
	rows, err := s.db.Query(q, args...)
	if err != nil {
		writeJSON(w, 500, map[string]any{"error": err.Error()})
		return
	}
	defer rows.Close()
	out := []KV{}
	for rows.Next() {
		var kv KV
		if err := rows.Scan(&kv.ID, &kv.Name); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		out = append(out, kv)
	}
	writeJSON(w, 200, out)
}

func (s *Server) listKV(w http.ResponseWriter, query string, idCol, nameCol string) {
	rows, err := s.db.Query(query)
	if err != nil {
		writeJSON(w, 500, map[string]any{"error": err.Error()})
		return
	}
	defer rows.Close()
	out := []KV{}
	for rows.Next() {
		var kv KV
		if err := rows.Scan(&kv.ID, &kv.Name); err != nil {
			writeJSON(w, 500, map[string]any{"error": err.Error()})
			return
		}
		out = append(out, kv)
	}
	writeJSON(w, 200, out)
}

func (s *Server) exists(table, pk string, id int) (bool, error) {
	// Safe-ish because table/pk are hardcoded by us.
	q := "SELECT 1 FROM " + table + " WHERE " + pk + " = ? LIMIT 1"
	var one int
	err := s.db.QueryRow(q, id).Scan(&one)
	if err == nil {
		return true, nil
	}
	if errors.Is(err, sql.ErrNoRows) {
		return false, nil
	}
	return false, err
}

// ===== small helpers =====

func queryInt(r *http.Request, key string, def int) int {
	s := r.URL.Query().Get(key)
	if s == "" {
		return def
	}
	n, err := strconv.Atoi(s)
	if err != nil {
		return def
	}
	return n
}

func clampInt(v, min, max int) int {
	if v < min {
		return min
	}
	if v > max {
		return max
	}
	return v
}
