const express = require('express');
const fs = require('fs');
const path = require('path');
const app = express();

app.get('/api/view', (req, res) => {
    const filename = req.query.file;
    
    // INSECURE: Appending raw user input straight to a directory path
    const targetPath = path.join(__dirname, 'public', filename);

    fs.readFile(targetPath, 'utf8', (err, data) => {
        if (err) {
            return res.status(404).send('File not found');
        }
        res.send(data);
    });
});

app.listen(3000, () => console.log('Server running on port 3000'));
