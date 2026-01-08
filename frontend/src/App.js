import React, { useState, useEffect } from 'react';
import './App.css';

function App() {
  const [hotels, setHotels] = useState([]);
  const [searchTerm, setSearchTerm] = useState('');

  useEffect(() => {
    const fetchHotels = () => {
      let url = 'http://localhost:3001/api/hotels';
      if (searchTerm) {
        url += `?location=${searchTerm}`;
      }
      fetch(url)
        .then(response => response.json())
        .then(data => setHotels(data))
        .catch(error => console.error('Error fetching hotels:', error));
    };

    const debounceTimeout = setTimeout(fetchHotels, 500); // Debounce API calls

    return () => clearTimeout(debounceTimeout);
  }, [searchTerm]);

  return (
    <div className="App">
      <header className="App-header">
        <h1>Hotel Price Comparator</h1>
        <input
          type="text"
          placeholder="Enter a location"
          value={searchTerm}
          onChange={e => setSearchTerm(e.target.value)}
        />
      </header>
      <div className="hotel-list">
        {hotels.map(hotel => (
          <div key={hotel.id} className="hotel">
            <h2>{hotel.name}</h2>
            <p>Rating: {hotel.rating}</p>
            <div className="price-list">
              {hotel.prices.map(priceInfo => (
                <div key={priceInfo.platform} className="price-item">
                  <span>{priceInfo.platform}:</span>
                  <span>${priceInfo.price}</span>
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

export default App;
