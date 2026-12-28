package com.pizzapetes.backend.entity;

import jakarta.persistence.*;

@Entity
@Table(name = "profile_photos")
public class ProfilePhoto {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false, unique = true)
    private User user;
    @Column(name = "content_type", nullable = false, length = 40)
    private String contentType;
    @Column(name = "image_data", nullable = false, columnDefinition = "bytea")
    private byte[] imageData;

    protected ProfilePhoto() {}
    public ProfilePhoto(User user, String contentType, byte[] imageData) {
        this.user = user; this.contentType = contentType; this.imageData = imageData;
    }
    public Long getId() { return id; }
    public User getUser() { return user; }
    public String getContentType() { return contentType; }
    public void setContentType(String contentType) { this.contentType = contentType; }
    public byte[] getImageData() { return imageData; }
    public void setImageData(byte[] imageData) { this.imageData = imageData; }
}
