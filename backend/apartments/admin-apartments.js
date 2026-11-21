import { getToken } from './auth.js'; // Assuming auth.js provides a way to get the token

document.addEventListener('DOMContentLoaded', () => {
    const addApartmentForm = document.getElementById('add-apartment-form');
    const apartmentNameInput = document.getElementById('apartment-name');
    const categorySelect = document.getElementById('category');
    const countySelect = document.getElementById('county');
    const latitudeInput = document.getElementById('latitude');
    const longitudeInput = document.getElementById('longitude');
    const priceInput = document.getElementById('price');
    const totalUnitsInput = document.getElementById('total-units');
    const availableUnitsInput = document.getElementById('available-units');
    const descriptionTextarea = document.getElementById('description');
    const hasGasCheckbox = document.getElementById('has-gas');
    const hasWaterCheckbox = document.getElementById('has-water');
    const hasElectricityCheckbox = document.getElementById('has-electricity');
    const imageUrlsTextarea = document.getElementById('image-urls');

    // Derive API base URL from a global override or the current origin.
    // Allows running on different hosts/ports without hardcoded values.
    const API_BASE_URL = window.API_BASE_URL || `${window.location.origin}/api/v1`;

    // Error message elements
    const apartmentNameError = document.getElementById('apartment-name-error');
    const categoryError = document.getElementById('category-error');
    const countyError = document.getElementById('county-error');
    const latitudeError = document.getElementById('latitude-error');
    const longitudeError = document.getElementById('longitude-error');
    const priceError = document.getElementById('price-error');
    const totalUnitsError = document.getElementById('total-units-error');
    const availableUnitsError = document.getElementById('available-units-error');


    async function fetchCategories() {
        try {
            const token = getToken();
            const headers = {
                'Content-Type': 'application/json',
            };
            if (token) {
                headers['Authorization'] = `Token ${token}`;
            }
            const response = await fetch(`${API_BASE_URL}/categories/`, { headers });
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            const categories = await response.json();
            populateSelect(categorySelect, categories, 'Select Category');
        } catch (error) {
            console.error('Error fetching categories:', error);
            categorySelect.innerHTML = '<option value="">Error loading categories</option>';
        }
    }

    async function fetchCounties() {
        try {
            const token = getToken();
            const headers = {
                'Content-Type': 'application/json',
            };
            if (token) {
                headers['Authorization'] = `Token ${token}`;
            }
            const response = await fetch(`${API_BASE_URL}/counties/`, { headers });
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            const counties = await response.json();
            populateSelect(countySelect, counties, 'Select County');
        } catch (error) {
            console.error('Error fetching counties:', error);
            countySelect.innerHTML = '<option value="">Error loading counties</option>';
        }
    }

    function populateSelect(selectElement, data, defaultOptionText) {
        selectElement.innerHTML = `<option value="">${defaultOptionText}</option>`;
        data.forEach(item => {
            const option = document.createElement('option');
            option.value = item.id;
            option.textContent = item.name;
            selectElement.appendChild(option);
        });
    }

    addApartmentForm.addEventListener('submit', async (event) => {
        event.preventDefault();
        // Clear previous errors
        [apartmentNameError, categoryError, countyError, latitudeError, longitudeError, priceError, totalUnitsError, availableUnitsError]
            .forEach(el => el.textContent = '');

        const countyName = countySelect.options[countySelect.selectedIndex]?.text || 'Unknown County';

        const apartmentData = {
            name: apartmentNameInput.value.trim(),
            category: categorySelect.value, // Send category ID
            location: {
                // Fallback address to satisfy backend validation
                address: apartmentNameInput.value.trim() || `Property in ${countyName}`,
                county: countySelect.value, // Send county ID
                latitude: parseFloat(latitudeInput.value),
                longitude: parseFloat(longitudeInput.value),
            },
            price: parseFloat(priceInput.value),
            total_units: parseInt(totalUnitsInput.value, 10),
            available_units: parseInt(availableUnitsInput.value, 10),
            description: descriptionTextarea.value.trim(),
            has_gas: hasGasCheckbox.checked,
            has_water: hasWaterCheckbox.checked,
            has_electricity: hasElectricityCheckbox.checked,
            images_urls: imageUrlsTextarea.value.split(',').map(url => url.trim()).filter(url => url !== ''),
        };

        // Basic client-side validation
        let isValid = true;
        if (!apartmentData.name) { apartmentNameError.textContent = 'Apartment name is required.'; isValid = false; }
        if (!apartmentData.category) { categoryError.textContent = 'Category is required.'; isValid = false; }
        if (!apartmentData.location.county) { countyError.textContent = 'County is required.'; isValid = false; }
        if (isNaN(apartmentData.location.latitude)) { latitudeError.textContent = 'Valid latitude is required.'; isValid = false; }
        if (isNaN(apartmentData.location.longitude)) { longitudeError.textContent = 'Valid longitude is required.'; isValid = false; }
        if (isNaN(apartmentData.price) || apartmentData.price < 0) { priceError.textContent = 'Valid price is required.'; isValid = false; }
        if (isNaN(apartmentData.total_units) || apartmentData.total_units < 0) { totalUnitsError.textContent = 'Valid total units is required.'; isValid = false; }
        if (isNaN(apartmentData.available_units) || apartmentData.available_units < 0) { availableUnitsError.textContent = 'Valid available units is required.'; isValid = false; }
        if (apartmentData.available_units > apartmentData.total_units) {
            availableUnitsError.textContent = 'Available units cannot exceed total units.';
            isValid = false;
        }

        if (!isValid) {
            showToast('Please correct the errors in the form.', 'error');
            return;
        }

        try {
            const token = getToken();
            const headers = {
                'Content-Type': 'application/json',
            };
            if (token) {
                headers['Authorization'] = `Token ${token}`;
            }

            const response = await fetch(`${API_BASE_URL}/houses/`, {
                method: 'POST',
                headers: headers,
                body: JSON.stringify(apartmentData),
            });

            if (!response.ok) {
                const errorData = await response.json();
                console.error('Backend validation errors:', errorData);
                // Display backend errors
                if (errorData.name) apartmentNameError.textContent = errorData.name.join(' ');
                if (errorData.category) categoryError.textContent = errorData.category.join(' ');
                if (errorData.location) {
                    if (errorData.location.county) countyError.textContent = errorData.location.county.join(' ');
                    if (errorData.location.latitude) latitudeError.textContent = errorData.location.latitude.join(' ');
                    if (errorData.location.longitude) longitudeError.textContent = errorData.location.longitude.join(' ');
                }
                if (errorData.price) priceError.textContent = errorData.price.join(' ');
                if (errorData.total_units) totalUnitsError.textContent = errorData.total_units.join(' ');
                if (errorData.available_units) availableUnitsError.textContent = errorData.available_units.join(' ');

                throw new Error(`HTTP error! status: ${response.status} - ${JSON.stringify(errorData)}`);
            }

            addApartmentForm.reset();
            showToast('Apartment added successfully!', 'success');
        } catch (error) {
            console.error('Error adding apartment:', error);
            showToast('Error adding apartment.', 'error');
        }
    });

    fetchCategories();
    fetchCounties();

    function showToast(message, type = 'info') {
        const toastContainer = document.getElementById('toast-container');
        if (!toastContainer) {
            console.warn('Toast container not found.');
            return;
        }

        const toast = document.createElement('div');
        toast.className = `toast toast--${type}`;
        toast.innerHTML = `<span>${message}</span>`;
        toastContainer.appendChild(toast);

        setTimeout(() => {
            toast.remove();
        }, 3000);
    }
});