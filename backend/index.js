const express = require('express');
const cors = require('cors');

const app = express();
const port = 3001;

app.use(cors());

const hotels = [
  {
    id: 1,
    name: 'Hotel A',
    location: 'New York',
    rating: 4.5,
    prices: [
      { platform: 'Booking.com', price: 100 },
      { platform: 'Expedia', price: 105 },
      { platform: 'Hotels.com', price: 102 }
    ]
  },
  {
    id: 2,
    name: 'Hotel B',
    location: 'New York',
    rating: 4.0,
    prices: [
      { platform: 'Booking.com', price: 150 },
      { platform: 'Expedia', price: 145 },
      { platform: 'Hotels.com', price: 155 }
    ]
  },
  {
    id: 3,
    name: 'Hotel C',
    location: 'Los Angeles',
    rating: 4.8,
    prices: [
      { platform: 'Booking.com', price: 200 },
      { platform: 'Expedia', price: 210 },
      { platform: 'Hotels.com', price: 205 }
    ]
  },
];

app.get('/api/hotels', (req, res) => {
  const { location } = req.query;
  if (location) {
    const filteredHotels = hotels.filter(hotel => hotel.location.toLowerCase() === location.toLowerCase());
    res.json(filteredHotels);
  } else {
    res.json(hotels);
  }
});

app.listen(port, () => {
  console.log(`Server is running on http://localhost:${port}`);
});
