const express = require('express');
const app = express();
app.use(express.json()); // Vulnerable if custom deep-merge utility is used below

// Insecure recursive merge function
function unsafeMerge(target, source) {
    for (let key in source) {
        if (typeof target[key] === 'object' && typeof source[key] === 'object') {
            unsafeMerge(target[key], source[key]);
        } else {
            target[key] = source[key];
        }
    }
    return target;
}

app.post('/api/profile', (req, res) => {
    let userProfile = { name: "Guest", role: "user" };
    let inputData = req.body;

    // INSECURE: Merging malicious JSON can pollute Object.prototype
    unsafeMerge(userProfile, inputData);

    res.json({ message: "Profile updated successfully", profile: userProfile });
});

app.get('/api/admin', (req, res) => {
    let checkUser = {};
    // If administrative check assumes "isAdmin" defaults to falsy, it can be bypassed
    if (checkUser.isAdmin) { 
        res.send("Welcome to the secret Admin panel!");
    } else {
        res.status(403).send("Access Denied");
    }
});

app.listen(3000, () => console.log('Server running on port 3000'));
