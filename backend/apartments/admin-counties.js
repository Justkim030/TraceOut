import { getToken } from './auth.js'; // Assuming auth.js provides a way to get the token

document.addEventListener('DOMContentLoaded', () => {
    const addCountyForm = document.getElementById('add-county-form');
    const countyNameInput = document.getElementById('county-name');
    const countiesList = document.getElementById('counties-list');
    const countyNameError = document.getElementById('county-name-error');

    // Derive API base URL from a global override or the current origin.
    // Allows running on different hosts/ports without hardcoded values.
    const API_BASE_URL = window.API_BASE_URL || `${window.location.origin}/api/v1`;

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
            displayCounties(counties);
        } catch (error) {
            console.error('Error fetching counties:', error);
            countiesList.innerHTML = `<tr><td colspan="3" class="text-center text-danger">Error loading counties.</td></tr>`;
        }
    }

    function displayCounties(counties) {
        countiesList.innerHTML = '';
        if (counties.length === 0) {
            countiesList.innerHTML = `<tr><td colspan="3" class="text-center text-secondary">No counties added yet.</td></tr>`;
            return;
        }
        counties.forEach(county => {
            const row = document.createElement('tr');
            row.innerHTML = `
                <td>${county.id}</td>
                <td>${county.name}</td>
                <td>
                    <button class="btn btn-ghost btn-sm delete-county-btn" data-id="${county.id}">Delete</button>
                </td>
            `;
            countiesList.appendChild(row);
        });

        document.querySelectorAll('.delete-county-btn').forEach(button => {
            button.addEventListener('click', handleDeleteCounty);
        });
    }

    async function handleDeleteCounty(event) {
        const countyId = event.target.dataset.id;
        if (!confirm(`Are you sure you want to delete county ID ${countyId}?`)) {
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

            const response = await fetch(`${API_BASE_URL}/counties/${countyId}/`, {
                method: 'DELETE',
                headers: headers,
            });

            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }

            fetchCounties();
            showToast('County deleted successfully!', 'success');
        } catch (error) {
            console.error('Error deleting county:', error);
            showToast('Error deleting county.', 'error');
        }
    }

    addCountyForm.addEventListener('submit', async (event) => {
        event.preventDefault();
        countyNameError.textContent = '';

        const countyName = countyNameInput.value.trim();
        if (!countyName) {
            countyNameError.textContent = 'County name cannot be empty.';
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

            const response = await fetch(`${API_BASE_URL}/counties/`, {
                method: 'POST',
                headers: headers,
                body: JSON.stringify({ name: countyName }),
            });

            if (!response.ok) {
                const errorData = await response.json();
                if (errorData.name) {
                    countyNameError.textContent = errorData.name.join(' ');
                } else {
                    throw new Error(`HTTP error! status: ${response.status} - ${JSON.stringify(errorData)}`);
                }
                return;
            }

            countyNameInput.value = '';
            fetchCounties();
            showToast('County added successfully!', 'success');
        } catch (error) {
            console.error('Error adding county:', error);
            showToast('Error adding county.', 'error');
        }
    });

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