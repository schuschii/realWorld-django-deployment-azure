# RealWorld Django Deployment to Azure with Terraform

This project deploys the [RealWorld Django application](https://github.com/Sean-Miningah/realWorld-DjangoRestFramework) to Azure using Terraform. The RealWorld app is a Medium-like blogging platform showcasing a full-stack Django REST API with user authentication, articles, and comments. This repository automates infrastructure provisioning and application deployment using Docker and Terraform.

![Architecture Diagram](topology.png)

---

## Features
- **Terraform**: Provisions Azure resources (VM, networking, PostgreSQL database).
- **Docker**: Runs the Django app in a containerized environment.
- **Azure Service Principal**: Enables secure authentication for resource management.
- **Scripts**: Automate setup, deployment, testing, and cleanup.
- **Endpoints**: Supports `/health/`, `/swagger/`, and `/admin/` for monitoring and management.

---

## Prerequisites
Ensure the following are installed:
- [Docker](https://docs.docker.com/get-docker/)
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli)
- [Terraform](https://developer.hashicorp.com/terraform/downloads)
- [Git](https://git-scm.com/downloads)

## Project Structure
```plaintext
├── app/                    # Django RealWorld app (settings, URLs, Docker config)
├── terraform/              # Terraform configurations and scripts
│   ├── scripting/          # Automation scripts for setup, deploy, and cleanup
│   └── testing/            # Test scripts for infrastructure and endpoints
├── topology.png            # Architecture diagram
└── README.md               # Project documentation
```

## Setup Instructions

1. **Clone the repository and go to terraform folder**
```bash
   git clone https://github.com/schuschii/realWorld-django-deployment-azure
   cd terraform
```

2. **Create the initial .env file and login to Azure:**
This will open a browser for authentication. Select your account and finish the login in terminal.
Get your subscription ID from Azure and add it to the .env file and save it.
Note: Keep .env secure; add it to .gitignore to avoid committing sensitive data.

```bash
    cp sample.env .env
    az login
 ```

3. **Make scripts executable**
```bash
cd scripting
chmod +x setup.sh generate_key.sh backend-init.sh postgres-init.sh start.sh stop.sh deploy.sh
cd ..
```

4. **Run setup script in scripting folder:**
The setup.sh script initializes Terraform, generates SSH keys, and creates an Azure Service Principal for authentication.
```bash
./scripting/setup.sh
```

5. **Start provisioning of Azure resources:** 
The start.sh script formats, validates, and applies the Terraform configuration to create the VM, networking, and PostgreSQL database.
```bash
./scripting/start.sh
```

6. **Deployment of realWorld application:**
The deploy.sh script builds the Docker image, pushes it to Azure Container Registry (ACR), and runs the container on the VM.
```bash
./scripting/deploy.sh
```

7. **Verify Deployment:**
After deployment, check the application endpoints using the public IP of Application Gateways. 
Retrieve the IP from terraform outputs in terraform folder: 
```bash
terraform output app_gw_public_ip  
```

Replace <vm-public-ip> in the commands below with the outputted IP address (e.g., 74.248.129.179).

- Health check
curl http://`<vm-public-ip>`:8000/health/
- Swagger UI
curl http://`<vm-public-ip>`:8000/swagger/
- Admin login (requires superuser)
curl http://`<vm-public-ip>`:8000/admin/

8. **Run tests (optional):**
Test the infrastructure and endpoints:
```bash
cd testing
chmod +x resource_test.sh # make the script executable
./resource_test.sh # run tests
cd ..
```

9. **Clean up Azure resources:**
To prevent unnecessary costs clean up all the Azure resources.
```bash
.scripting/stop.sh
```

## Troubleshooting
- Azure CLI login fails → Ensure you are using the correct account and subscription ID in .env.
- Terraform errors → Run terraform fmt && terraform validate to check syntax; delete .terraform/ if state lock issues occur.
- Permission denied on scripts → Make scripts executable with chmod +x *.sh.
- Docker issues → Ensure Docker is installed and the daemon is running.

## Contributing
Fork the repository, make changes, and submit a pull request. Ensure tests pass before submitting.

## License
MIT License. See See [LICENSE](https://opensource.org/license/MIT) for details. for details.