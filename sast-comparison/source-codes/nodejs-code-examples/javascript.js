const express = require('express');
const { exec } = require('child_process');
const app = express();

// Vulnerable endpoint that pings a host provided by the user
app.get('/api/ping', (req, res) => {
    const targetHost = req.query.host;

    // INSECURE: Direct concatenation of user input into a shell command
    exec(`ping -c 1 ${targetHost}`, (error, stdout, stderr) => {
        if (error) {
            return res.status(500).send(`Error: ${stderr}`);
        }
        res.send(`Results:\n${stdout}`);
    });
});

app.listen(3000, () => console.log('Server running on port 3000'));
