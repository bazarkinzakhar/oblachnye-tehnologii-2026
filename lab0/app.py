import os
import psycopg
from flask import Flask, request, render_template_string

app = Flask(__name__)

@app.route("/api/items", methods=["GET", "POST"])
def items():
	url = os.getenv("DATABASE_URL", "postgresql://app:app@localhost:5432/app")
	with psycopg.connect(url) as conn:
		conn.execute("CREATE TABLE IF NOT EXISTS items (id serial PRIMARY KEY, text text NOT NULL)")
		if request.method == "POST":
			conn.execute("INSERT INTO items (text) VALUES (%s)", (request.form["text"],))
		rows = conn.execute("SELECT text FROM items ORDER BY id").fetchall()
	return render_template_string(
		"<p>Сервер: {{ server }}</p><ul>{% for row in rows %}<li>{{ row[0] }}</li>{% endfor %}</ul>",
		rows=rows, server=os.getenv("HOSTNAME", "local")
	)

if __name__ == "__main__":
	app.run(host="127.0.0.1", port=5001)
