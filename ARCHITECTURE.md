# 🏗️ EnterpriseGrid Architecture

This document provides a technical deep-dive into the architecture of **EnterpriseGrid**. It covers the system's design philosophy, data flow, and infrastructure components.

---

## 🗺️ High-Fidelity ASCII Visualization

This text-based diagram provides a structural overview of the system. You can "zoom" by adjusting your browser's font size (Ctrl + / Ctrl -).

```text
                                  ___________________________________
                                 |                                   |
                                 |         EXTERNAL TRAFFIC          |
                                 |___________________________________|
                                                   |
                                                   | Port: 8080 (TCP)
                                                   v
  ___________________________________________________________________________________________
 |                                                                                           |
 |                                  ENTERPRISEGRID-PROXY                                     |
 |                            (Nginx Reverse Proxy / Entrypoint)                             |
 |___________________________________________________________________________________________|
           |                   |                   |                   |                   |
    /hr/   |           /parol/ |           /sell/  |           /tax/   |           /vat/   |
    _______v_______     _______v_______     _______v_______     _______v_______     _______v_______
   |               |   |               |   |               |   |               |   |               |
   | ENTERPRISE-HR |   | ENTERPRISE-PR |   | ENTERPRISE-SL |   | ENTERPRISE-TX |   | ENTERPRISE-VT |
   |  (Micro-Mod)  |   |  (Micro-Mod)  |   |  (Micro-Mod)  |   |  (Micro-Mod)  |   |  (Micro-Mod)  |
   |_______________|   |_______________|   |_______________|   |_______________|   |_______________|
           |                   |                   |                   |                   |
           |___________________|___________________|___________________|___________________|
                                                   |
                                    INTERNAL DOCKER NETWORK (enterprisegrid_default)
                                   [ Isolated / No Direct External Access ]
```

---

## 🧩 Component Breakdown

### 1. Reverse Proxy (enterprisegrid-proxy)
*   **Technology**: Nginx (Alpine-based)
*   **Role**: Acts as the gatekeeper for all incoming traffic.
*   **Logic**: Parses the request URI and routes it to the appropriate micro-module based on the path (e.g., `/hr/` -> `enterprisegrid-hr`).
*   **Security**: Terminating external connections and handling headers.

### 2. Business Micro-Modules
Each module is a self-contained web service:
*   **Isolation**: Every module runs its own Nginx instance and has its own isolated filesystem.
*   **Static Assets**: HTML/CSS assets are baked directly into the container images for maximum portability and performance.
*   **Scalability**: Modules can be updated, restarted, or scaled independently without affecting the rest of the system.

### 3. Integrated Registry Workflow
The system is designed for a modern DevOps lifecycle:
*   **Tagging**: Images are automatically prefixed with the `boniyeamin/` namespace.
*   **Deployment**: The `run.sh` script automates the sequence of building, tagging, and pushing to Docker Hub.

---

## 🔄 Data Flow

1.  **Request**: A client requests `http://localhost:8080/hr/`.
2.  **Ingress**: The `enterprisegrid-proxy` container receives the request on port 80 (mapped to 8080).
3.  **Routing**: Nginx matches the `/hr/` location block and performs a `proxy_pass` to the internal hostname `hr`.
4.  **Internal Resolution**: Docker's internal DNS resolves `hr` to the private IP of the `enterprisegrid-hr` container.
5.  **Response**: The HR module serves its `index.html` back to the proxy, which then delivers it to the client.

---

## 🔍 Interactivity & Zooming

For the best experience when viewing the **Mermaid** diagrams in the README or this document:

*   **Zooming**: Hold `Ctrl` and use the mouse wheel (or `+` / `-` keys) in your browser to scale the visualizations.
*   **Full Screen**: On GitHub, you can click on any Mermaid diagram to view the raw SVG source or right-click -> "Open Image in New Tab" to see a full-sized, zoomable version.
*   **Text Search**: Since the ASCII diagram above is text-based, you can use `Ctrl + F` to search for specific components or port numbers.

---
*Created by **Boni Yeamin** — [EnterpriseGrid Project](https://github.com/boniyeamincse/EnterpriseGrid)*
