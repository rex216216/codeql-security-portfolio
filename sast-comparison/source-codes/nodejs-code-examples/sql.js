const express = require('express');
const sqlite3 = require('sqlite3').verbose();
const app = express();
const db = new sqlite3.Database(':memory:');

// Seed database dummy data
db.serialize(() => {
    db.run("CREATE TABLE users (id INT, username TEXT, password TEXT)");
    db.run("INSERT INTO users VALUES (1, 'admin', 'SuperSecret123!')");
});

app.get('/api/user', (req, res) => {
    const username = req.query.username;

    // INSECURE: String interpolation allows query structure manipulation
    const query = `SELECT id, username FROM users WHERE username = '${username}'`;
    
    db.all(query, [], (err, rows) => {
        if (err) {
            return res.status(500).send(err.message);
        }
        res.json(rows);
    });
});

app.listen(3000, () => console.log('Server running on port 3000'));
