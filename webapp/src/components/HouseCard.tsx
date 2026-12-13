import { ArrowUpRight, BedDouble, Heart, MapPin } from "lucide-react";
import { Link } from "react-router-dom";
import type { House } from "../api";

export function HouseCard({
  house,
  favorite = false,
  onFavorite,
}: {
  house: House;
  favorite?: boolean;
  onFavorite?: (house: House) => void;
}) {
  const image = house.images?.[0]?.image;
  return (
    <article className="house-card">
      <Link className="house-image-link" to={`/property/${house.id}`}>
        <div className="house-image">
          {image ? <img src={image} alt={house.name} loading="lazy" /> : <div className="image-placeholder"><HouseIcon /></div>}
          <span className="image-badge">{house.category?.name || "Rental"}</span>
        </div>
      </Link>
      {onFavorite && (
        <button
          className={`favorite-button ${favorite ? "is-favorite" : ""}`}
          onClick={() => onFavorite(house)}
          aria-label={favorite ? "Remove from saved" : "Save property"}
        ><Heart size={18} fill={favorite ? "currentColor" : "none"} /></button>
      )}
      <div className="house-info">
        <div className="house-card-heading">
          <Link to={`/property/${house.id}`}><h3>{house.name}</h3></Link>
          <Link to={`/property/${house.id}`} className="subtle-arrow" aria-label={`View ${house.name}`}><ArrowUpRight size={17} /></Link>
        </div>
        <p className="house-location"><MapPin size={14} /> {house.location?.address || "Kenya"}</p>
        <div className="house-card-bottom">
          <strong>{house.formatted_price || `KES ${Number(house.price).toLocaleString()}`}<small> / month</small></strong>
          <span><BedDouble size={15} /> {house.available_units} available</span>
        </div>
      </div>
    </article>
  );
}

function HouseIcon() {
  return <span className="placeholder-house">⌂</span>;
}
