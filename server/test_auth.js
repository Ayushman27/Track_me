const axios = require('axios');

async function test() {
  try {
    const res = await axios.get('http://127.0.0.1:3000/api/v1/dashboard/admin', {
      headers: {
        'Authorization': 'Bearer testtoken123'
      }
    });
    console.log("Success:", res.data);
  } catch (err) {
    console.error("Error:", err.response ? err.response.data : err.message);
  }
}
test();
